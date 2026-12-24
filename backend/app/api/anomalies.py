"""Anomali pengeluaran dan harga bahan (PRD 3.9, E3-02)."""

from datetime import datetime
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy import text

from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.core.errors import AppError
from app.services.evaluation import as_json, ensure_evaluation
from app.services.ledger import bump_data_version

router = APIRouter(prefix="/anomalies", tags=["anomalies"])

COLUMNS = (
    "id, code, severity, transaction_id, receipt_id, item_master_id, facts, status, created_at"
)


class AnomalyOut(BaseModel):
    id: UUID
    code: str
    severity: str
    summary: str
    facts: dict[str, Any]
    status: str
    transaction_id: UUID | None
    receipt_id: UUID | None
    item_master_id: UUID | None
    created_at: datetime


class AnomalyListOut(BaseModel):
    items: list[AnomalyOut]


class AnomalyPatchIn(BaseModel):
    status: Literal["wajar", "salah_catat"]


def _out(r: Any) -> AnomalyOut:
    facts = dict(as_json(r.facts))
    return AnomalyOut(
        id=r.id,
        code=r.code,
        severity=r.severity,
        summary=facts.pop("summary", ""),
        facts=facts,
        status=r.status,
        transaction_id=r.transaction_id,
        receipt_id=r.receipt_id,
        item_master_id=r.item_master_id,
        created_at=r.created_at,
    )


@router.get("", response_model=AnomalyListOut)
async def list_anomalies(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    status: Annotated[Literal["baru", "wajar", "salah_catat"], Query()] = "baru",
) -> AnomalyListOut:
    await ensure_evaluation(bid)  # menyegarkan A01 untuk minggu berjalan
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    f"SELECT {COLUMNS} FROM anomalies WHERE status = :st "
                    "ORDER BY created_at DESC, id"
                ),
                {"st": status},
            )
        ).all()
    return AnomalyListOut(items=[_out(r) for r in rows])


@router.patch("/{anomaly_id}", response_model=AnomalyOut)
async def patch_anomaly(
    anomaly_id: UUID,
    body: AnomalyPatchIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> AnomalyOut:
    """'wajar': tidak dihitung di A_tinggi. 'salah_catat': pengguna mengoreksi transaksi terkait."""
    async with tenant_session(bid) as s:
        row = (
            await s.execute(
                text(f"UPDATE anomalies SET status = :st WHERE id = :id RETURNING {COLUMNS}"),
                {"st": body.status, "id": anomaly_id},
            )
        ).first()
        if row is None:
            raise AppError(404, "ANOMALY_NOT_FOUND", "Anomali tidak ditemukan.")
        await bump_data_version(s, bid)  # A_tinggi memengaruhi skor Efisiensi Biaya
    return _out(row)
