"""Endpoint impor mutasi bank CSV: preview dan commit (PRD B2-04, 3.9, 5.3)."""

from datetime import date
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, File, UploadFile, status
from pydantic import BaseModel, Field
from sqlalchemy import text

from app.core.crypto import decrypt_text, encrypt_text
from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.core.errors import AppError
from app.services.ledger import (
    apply_tx_to_daily_aggregate,
    bump_data_version,
    parse_bank_csv,
    touch_streak,
)

router = APIRouter(prefix="/imports", tags=["imports"])


class ImportRowOut(BaseModel):
    id: UUID
    occurred_on: date
    description: str
    direction: str
    amount: int
    match_status: str


class ImportSummaryOut(BaseModel):
    cocok: int
    belum_tercatat: int
    duplikat: int


class ImportPreviewOut(BaseModel):
    import_id: UUID
    rows_preview: list[ImportRowOut]
    summary: ImportSummaryOut


class ImportDecisionIn(BaseModel):
    row_id: UUID
    action: Literal["create", "skip"]
    tag: Literal["usaha", "pribadi", "belum_ditag"] = "belum_ditag"
    category_code: str | None = None


class ImportCommitIn(BaseModel):
    decisions: list[ImportDecisionIn] = Field(default_factory=list)


class ImportCommitOut(BaseModel):
    created: int
    skipped: int
    data_version: int


@router.post("/bank-csv", response_model=ImportPreviewOut, status_code=status.HTTP_201_CREATED)
async def upload_bank_csv(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    file: Annotated[UploadFile, File(...)],
) -> ImportPreviewOut:
    raw = await file.read()
    parsed = parse_bank_csv(raw)

    async with tenant_session(bid) as s:
        existing_hashes = set(
            (
                await s.execute(
                    text(
                        "SELECT ir.row_hash FROM import_rows ir "
                        "JOIN imports i ON i.id = ir.import_id "
                        "WHERE i.business_id = :bid"
                    ),
                    {"bid": bid},
                )
            )
            .scalars()
            .all()
        )
        existing_txs = (
            await s.execute(
                text("SELECT occurred_on, amount, type FROM transactions WHERE deleted_at IS NULL")
            )
        ).all()
        tx_keys = {
            (r.occurred_on, r.amount, "kredit" if r.type in ("sale", "capital_in") else "debit")
            for r in existing_txs
        }

        import_id = (
            await s.execute(
                text(
                    "INSERT INTO imports (business_id, filename, row_count, status) "
                    "VALUES (:bid, :fn, :cnt, 'preview') RETURNING id"
                ),
                {"bid": bid, "fn": file.filename or "mutasi.csv", "cnt": len(parsed)},
            )
        ).scalar_one()

        preview: list[ImportRowOut] = []
        counts = {"cocok": 0, "belum_tercatat": 0, "duplikat": 0}
        seen_in_file: set[str] = set()

        for row in parsed:
            if row.row_hash in existing_hashes or row.row_hash in seen_in_file:
                match_status = "duplikat"
            elif (row.occurred_on, row.amount, row.direction) in tx_keys:
                match_status = "cocok"
            else:
                match_status = "belum_tercatat"
            seen_in_file.add(row.row_hash)
            counts[match_status] += 1

            # Hindari pelanggaran UNIQUE(import_id, row_hash) jika baris identik dalam 1 file
            stored_hash = (
                row.row_hash if match_status != "duplikat" else f"{row.row_hash}:{len(preview)}"
            )
            row_id = (
                await s.execute(
                    text(
                        "INSERT INTO import_rows "
                        "(import_id, row_hash, occurred_on, description, direction, amount, "
                        "match_status) VALUES (:iid, :rh, :occ, :desc, :dir, :amt, :ms) "
                        "RETURNING id"
                    ),
                    {
                        "iid": import_id,
                        "rh": stored_hash,
                        "occ": row.occurred_on,
                        "desc": encrypt_text(row.description, bid),
                        "dir": row.direction,
                        "amt": row.amount,
                        "ms": match_status,
                    },
                )
            ).scalar_one()
            preview.append(
                ImportRowOut(
                    id=row_id,
                    occurred_on=row.occurred_on,
                    description=row.description,
                    direction=row.direction,
                    amount=row.amount,
                    match_status=match_status,
                )
            )

    return ImportPreviewOut(
        import_id=import_id,
        rows_preview=preview,
        summary=ImportSummaryOut(**counts),
    )


@router.post("/{import_id}/commit", response_model=ImportCommitOut)
async def commit_bank_csv(
    import_id: UUID,
    body: ImportCommitIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ImportCommitOut:
    async with tenant_session(bid) as s:
        imp = (
            await s.execute(
                text("SELECT id, status FROM imports WHERE id = :id"),
                {"id": import_id},
            )
        ).first()
        if imp is None:
            raise AppError(404, "IMPORT_NOT_FOUND", "Data impor tidak ditemukan.")

        acc_row = (
            await s.execute(text("SELECT id FROM accounts ORDER BY created_at LIMIT 1"))
        ).first()
        if acc_row is None:
            raise AppError(422, "ACCOUNT_REQUIRED", "Akun usaha belum tersedia.")

        created = 0
        skipped = 0
        for dec in body.decisions:
            if dec.action == "skip":
                skipped += 1
                continue
            r = (
                await s.execute(
                    text(
                        "SELECT id, occurred_on, description, direction, amount, transaction_id "
                        "FROM import_rows WHERE id = :rid AND import_id = :iid"
                    ),
                    {"rid": dec.row_id, "iid": import_id},
                )
            ).first()
            if r is None or r.transaction_id is not None:
                skipped += 1
                continue

            tx_type = "sale" if r.direction == "kredit" else "expense"
            tx_id = (
                await s.execute(
                    text(
                        "INSERT INTO transactions "
                        "(business_id, account_id, type, category_code, amount, occurred_on, "
                        "tag, source, import_row_id, client_uuid, note) "
                        "VALUES (:bid, :aid, :type, :cat, :amt, :occ, :tag, 'bank_import', "
                        ":irid, :cu, :note) RETURNING id"
                    ),
                    {
                        "bid": bid,
                        "aid": acc_row.id,
                        "type": tx_type,
                        "cat": dec.category_code,
                        "amt": r.amount,
                        "occ": r.occurred_on,
                        "tag": dec.tag,
                        "irid": r.id,
                        "cu": uuid4(),
                        "note": decrypt_text(r.description, bid)[:200],
                    },
                )
            ).scalar_one()
            await s.execute(
                text("UPDATE import_rows SET transaction_id = :txid WHERE id = :rid"),
                {"txid": tx_id, "rid": r.id},
            )
            await apply_tx_to_daily_aggregate(
                s, bid, r.occurred_on, tx_type, dec.category_code, r.amount, dec.tag, sign=1
            )
            await touch_streak(s, bid, r.occurred_on)
            created += 1

        await s.execute(
            text("UPDATE imports SET status = 'committed' WHERE id = :id"),
            {"id": import_id},
        )
        dv = await bump_data_version(s, bid)

    return ImportCommitOut(created=created, skipped=skipped, data_version=dv)
