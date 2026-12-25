"""Endpoint sinkronisasi antrean offline: POST /sync/batch, GET /sync/changes (PRD 5.3)."""

from datetime import UTC, date, datetime
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError, IntegrityError

from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.services.ledger import (
    apply_tx_to_daily_aggregate,
    bump_data_version,
    is_idempotency_violation,
    touch_streak,
)

router = APIRouter(prefix="/sync", tags=["sync"])


class SyncOperationIn(BaseModel):
    type: Literal["create_transaction", "delete_transaction"]
    client_uuid: UUID
    payload: dict[str, Any]


class SyncBatchIn(BaseModel):
    operations: list[SyncOperationIn] = Field(max_length=100)


class SyncOpResultOut(BaseModel):
    client_uuid: UUID
    status: Literal["ok", "duplicate", "error"]
    server_id: UUID | None = None
    error: str | None = None


class SyncBatchOut(BaseModel):
    results: list[SyncOpResultOut]
    data_version: int


class SyncChangeOut(BaseModel):
    id: UUID
    type: str
    amount: int
    occurred_on: date
    tag: str
    deleted_at: datetime | None
    updated_at: datetime


class SyncChangesOut(BaseModel):
    changes: list[SyncChangeOut]
    next_cursor: str


@router.post("/batch", response_model=SyncBatchOut)
async def sync_batch(
    body: SyncBatchIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> SyncBatchOut:
    results: list[SyncOpResultOut] = []
    async with tenant_session(bid) as s:
        acc_row = (
            await s.execute(text("SELECT id FROM accounts ORDER BY created_at LIMIT 1"))
        ).first()
        default_acc_id: UUID | None = acc_row.id if acc_row else None

        for op in body.operations:
            if op.type == "create_transaction":
                existing = (
                    await s.execute(
                        text("SELECT id FROM transactions WHERE client_uuid = :cu"),
                        {"cu": op.client_uuid},
                    )
                ).first()
                if existing is not None:
                    results.append(
                        SyncOpResultOut(
                            client_uuid=op.client_uuid, status="duplicate", server_id=existing.id
                        )
                    )
                    continue
                if default_acc_id is None:
                    results.append(
                        SyncOpResultOut(
                            client_uuid=op.client_uuid,
                            status="error",
                            error="Akun kas belum tersedia.",
                        )
                    )
                    continue
                sp = await s.begin_nested()  # SAVEPOINT: satu operasi buruk tidak merusak batch
                try:
                    p = op.payload
                    tx_type = str(p["type"])
                    amt = int(p["amount"])
                    occ = date.fromisoformat(str(p["occurred_on"]))
                    tag = str(p.get("tag", "usaha"))
                    src = str(p.get("source", "manual"))
                    cat = p.get("category_code")
                    note = p.get("note")
                    acc_id = UUID(str(p["account_id"])) if p.get("account_id") else default_acc_id
                    tx_id = (
                        await s.execute(
                            text(
                                "INSERT INTO transactions "
                                "(business_id, account_id, type, category_code, amount, "
                                "occurred_on, tag, source, client_uuid, note) "
                                "VALUES (:bid, :aid, :type, :cat, :amt, :occ, :tag, :src, "
                                ":cu, :note) RETURNING id"
                            ),
                            {
                                "bid": bid,
                                "aid": acc_id,
                                "type": tx_type,
                                "cat": cat,
                                "amt": amt,
                                "occ": occ,
                                "tag": tag,
                                "src": src,
                                "cu": op.client_uuid,
                                "note": note,
                            },
                        )
                    ).scalar_one()
                    await apply_tx_to_daily_aggregate(s, bid, occ, tx_type, cat, amt, tag, sign=1)
                    await touch_streak(s, bid, occ)
                    await sp.commit()
                    results.append(
                        SyncOpResultOut(client_uuid=op.client_uuid, status="ok", server_id=tx_id)
                    )
                except (KeyError, ValueError, TypeError) as exc:
                    await sp.rollback()
                    results.append(
                        SyncOpResultOut(client_uuid=op.client_uuid, status="error", error=str(exc))
                    )
                except DBAPIError as exc:
                    await sp.rollback()
                    dup = None
                    if isinstance(exc, IntegrityError) and is_idempotency_violation(exc):
                        dup = (
                            await s.execute(
                                text("SELECT id FROM transactions WHERE client_uuid = :cu"),
                                {"cu": op.client_uuid},
                            )
                        ).first()
                    if dup is not None:  # balapan: operasi yang sama sudah masuk
                        results.append(
                            SyncOpResultOut(
                                client_uuid=op.client_uuid, status="duplicate", server_id=dup.id
                            )
                        )
                    else:
                        results.append(
                            SyncOpResultOut(
                                client_uuid=op.client_uuid,
                                status="error",
                                error="Operasi ditolak: data tidak memenuhi aturan.",
                            )
                        )
            elif op.type == "delete_transaction":
                old = (
                    await s.execute(
                        text(
                            "UPDATE transactions SET deleted_at = :now "
                            "WHERE client_uuid = :cu AND deleted_at IS NULL "
                            "RETURNING id, type, category_code, amount, occurred_on, tag"
                        ),
                        {"now": datetime.now(UTC), "cu": op.client_uuid},
                    )
                ).first()
                if old is not None:
                    await apply_tx_to_daily_aggregate(
                        s,
                        bid,
                        old.occurred_on,
                        old.type,
                        old.category_code,
                        old.amount,
                        old.tag,
                        -1,
                    )
                results.append(
                    SyncOpResultOut(
                        client_uuid=op.client_uuid,
                        status="ok",
                        server_id=old.id if old else None,
                    )
                )

        dv = await bump_data_version(s, bid)

    return SyncBatchOut(results=results, data_version=dv)


@router.get("/changes", response_model=SyncChangesOut)
async def sync_changes(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    since: Annotated[datetime | None, Query()] = None,
) -> SyncChangesOut:
    since_ts = since or datetime.fromtimestamp(0, tz=UTC)
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    "SELECT id, type, amount, occurred_on, tag, deleted_at, updated_at "
                    "FROM transactions WHERE updated_at > :since "
                    "ORDER BY updated_at ASC LIMIT 200"
                ),
                {"since": since_ts},
            )
        ).all()

    next_cursor = rows[-1].updated_at.isoformat() if rows else since_ts.isoformat()
    return SyncChangesOut(
        changes=[
            SyncChangeOut(
                id=r.id,
                type=r.type,
                amount=r.amount,
                occurred_on=r.occurred_on,
                tag=r.tag,
                deleted_at=r.deleted_at,
                updated_at=r.updated_at,
            )
            for r in rows
        ],
        next_cursor=next_cursor,
    )
