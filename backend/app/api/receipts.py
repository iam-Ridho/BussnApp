"""Endpoint scan, konfirmasi, dan hapus struk (PRD B1-01..B1-03, 5.3)."""

import json
from datetime import UTC, date, datetime
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, File, Form, UploadFile, status
from pydantic import BaseModel, Field
from sqlalchemy import text

from app.ai_gateway.gateway import check_daily_limit
from app.ai_gateway.ocr import OcrReceiptOut, compute_ocr_flags, extract_receipt
from app.core.config import get_settings
from app.core.crypto import encrypt_bytes, encrypt_json
from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.core.errors import AppError
from app.core.storage import get_storage
from app.rule_engine.anomalies import evaluate_a02
from app.rule_engine.scoring import jsonable
from app.services.ledger import (
    apply_tx_to_daily_aggregate,
    bump_data_version,
    classify_receipt_duplicate,
    compute_image_phash,
    normalize_name,
    touch_streak,
    trigram_similarity,
)

ITEM_MATCH_THRESHOLD = 0.6  # kemiripan trigram minimum antarstruk (PRD 3.9)

router = APIRouter(prefix="/receipts", tags=["receipts"])

MAX_RECEIPT_BYTES = int(1.5 * 1024 * 1024)


class ReceiptFlagsOut(BaseModel):
    kolom_kuning: list[str]
    total_mismatch: bool


class ReceiptDuplicateOut(BaseModel):
    level: Literal["none", "soft", "hard"]
    similar_receipt_id: UUID | None = None


class ReceiptScanOut(BaseModel):
    receipt_id: UUID
    ocr: OcrReceiptOut
    flags: ReceiptFlagsOut
    duplicate: ReceiptDuplicateOut


class ConfirmItemIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    qty: Decimal = Field(gt=0)
    unit_price: int = Field(ge=0)
    subtotal: int = Field(ge=0)
    item_master_id: UUID | None = None
    category_code: str = "bahan_baku"


class ReceiptConfirmIn(BaseModel):
    merchant: str = Field(min_length=1, max_length=120)
    date: date
    items: list[ConfirmItemIn] = Field(default_factory=list)
    total: int = Field(gt=0)
    force_duplicate: bool = False
    category_code: str = "bahan_baku"
    account_id: UUID | None = None
    client_uuid: UUID | None = None


class ReceiptImpactsOut(BaseModel):
    stok_updated: int
    hpp_updated: int
    anomalies: list[str]


class ReceiptConfirmOut(BaseModel):
    transaction_id: UUID
    impacts: ReceiptImpactsOut


@router.post("/scan", response_model=ReceiptScanOut)
async def scan_receipt(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    image: Annotated[UploadFile, File(...)],
    client_uuid: Annotated[UUID | None, Form()] = None,
) -> ReceiptScanOut:
    raw = await image.read()
    if not raw or len(raw) > MAX_RECEIPT_BYTES:
        raise AppError(422, "INVALID_IMAGE_SIZE", "Ukuran gambar struk maksimal 1,5 MB.")

    provider = getattr(get_settings(), "ocr_provider", "mock")
    async with tenant_session(bid) as s:  # batas 100 pindai per hari (PRD 4.5)
        await check_daily_limit(s, "ocr_receipt")
    ocr = await extract_receipt(raw, provider=provider)
    yellow, mismatch = compute_ocr_flags(ocr)

    merchant_str = ocr.merchant.value or ""
    merchant_norm = normalize_name(merchant_str)
    rec_date: date | None = None
    if ocr.date.value:
        try:
            rec_date = date.fromisoformat(ocr.date.value[:10])
        except ValueError:
            rec_date = None
    total_int = int(ocr.total.value) if ocr.total.value is not None else None
    phash = compute_image_phash(raw)

    image_key = f"receipts/{bid}/{client_uuid or uuid4()}.bin"
    get_storage().put(image_key, encrypt_bytes(raw, bid))  # gambar tersimpan terenkripsi

    async with tenant_session(bid) as s:
        candidates = (
            (
                await s.execute(
                    text(
                        "SELECT id, image_phash, merchant_norm, receipt_date, total "
                        "FROM receipts WHERE status IN ('scanned', 'confirmed') "
                        "ORDER BY created_at DESC LIMIT 200"
                    )
                )
            )
            .mappings()
            .all()
        )

        dup_level, similar_id = classify_receipt_duplicate(
            merchant_norm, rec_date, total_int, phash, list(candidates)
        )

        rec_id = (
            await s.execute(
                text(
                    "INSERT INTO receipts "
                    "(business_id, image_key, image_phash, merchant, merchant_norm, "
                    "receipt_date, total, ocr_json, status, duplicate_of) "
                    "VALUES (:bid, :ikey, :phash, :m, :mn, :rd, :tot, CAST(:oj AS jsonb), "
                    "'scanned', :dup) RETURNING id"
                ),
                {
                    "bid": bid,
                    "ikey": image_key,
                    "phash": phash,
                    "m": merchant_str or None,
                    "mn": merchant_norm or None,
                    "rd": rec_date,
                    "tot": total_int,
                    "oj": json.dumps(encrypt_json(json.loads(ocr.model_dump_json()), bid)),
                    "dup": similar_id if dup_level == "hard" else None,
                },
            )
        ).scalar_one()

        await s.execute(
            text(
                "INSERT INTO ai_events "
                "(business_id, task, provider, model, prompt_version, status, latency_ms) "
                "VALUES (:bid, 'ocr_receipt', :prov, :prov, '1.0', 'ok', :lat)"
            ),
            {"bid": bid, "prov": ocr.model.provider, "lat": ocr.model.latency_ms},
        )

    return ReceiptScanOut(
        receipt_id=rec_id,
        ocr=ocr,
        flags=ReceiptFlagsOut(kolom_kuning=yellow, total_mismatch=mismatch),
        duplicate=ReceiptDuplicateOut(level=dup_level, similar_receipt_id=similar_id),  # type: ignore[arg-type]
    )


@router.post(
    "/{receipt_id}/confirm",
    response_model=ReceiptConfirmOut,
    status_code=status.HTTP_201_CREATED,
)
async def confirm_receipt(
    receipt_id: UUID,
    body: ReceiptConfirmIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ReceiptConfirmOut:
    if body.date > date.today():
        raise AppError(422, "FUTURE_DATE", "Tanggal struk tidak boleh di masa depan.")

    async with tenant_session(bid) as s:
        rec = (
            await s.execute(
                text("SELECT id, status, duplicate_of FROM receipts WHERE id = :id"),
                {"id": receipt_id},
            )
        ).first()
        if rec is None:
            raise AppError(404, "RECEIPT_NOT_FOUND", "Struk tidak ditemukan.")
        if rec.duplicate_of is not None and not body.force_duplicate:
            raise AppError(409, "DUPLICATE_RECEIPT", "Struk terdeteksi duplikat.")

        acc_id = body.account_id
        if acc_id is None:
            acc = (
                await s.execute(text("SELECT id FROM accounts ORDER BY created_at LIMIT 1"))
            ).first()
            if acc is None:
                raise AppError(422, "ACCOUNT_REQUIRED", "Akun kas belum tersedia.")
            acc_id = acc.id

        tx_id = (
            await s.execute(
                text(
                    "INSERT INTO transactions "
                    "(business_id, account_id, type, category_code, amount, occurred_on, "
                    "tag, source, receipt_id, client_uuid, note) "
                    "VALUES (:bid, :aid, 'expense', :cat, :amt, :occ, 'usaha', 'receipt', "
                    ":rid, :cu, :note) RETURNING id"
                ),
                {
                    "bid": bid,
                    "aid": acc_id,
                    "cat": body.category_code,
                    "amt": body.total,
                    "occ": body.date,
                    "rid": receipt_id,
                    "cu": body.client_uuid or uuid4(),
                    "note": body.merchant[:200],
                },
            )
        ).scalar_one()

        stok_updated = 0
        hpp_updated = 0
        anomaly_ids: list[str] = []
        for item in body.items:
            imid = item.item_master_id
            if imid is None:
                norm = normalize_name(item.name)
                found = (
                    await s.execute(
                        text("SELECT id FROM item_master WHERE lower(canonical_name) = :n LIMIT 1"),
                        {"n": item.name.strip().lower()},
                    )
                ).first()
                if found is None and norm:
                    aliases = (
                        await s.execute(
                            text(
                                "SELECT ia.item_master_id AS id, ia.alias_norm FROM item_aliases ia"
                            )
                        )
                    ).all()
                    best_score, best_id = max(
                        ((trigram_similarity(norm, a.alias_norm), a.id) for a in aliases),
                        default=(0.0, None),
                    )
                    if best_id is not None and best_score >= ITEM_MATCH_THRESHOLD:
                        imid = best_id
                if found is not None:
                    imid = found.id
                if imid is None:
                    imid = (
                        await s.execute(
                            text(
                                "INSERT INTO item_master "
                                "(business_id, canonical_name, unit, last_unit_price, stock_qty, "
                                "category_code) VALUES (:bid, :cn, 'pcs', :up, 0, :cat) "
                                "RETURNING id"
                            ),
                            {
                                "bid": bid,
                                "cn": item.name.strip(),
                                "up": item.unit_price,
                                "cat": item.category_code,
                            },
                        )
                    ).scalar_one()
                    if norm:
                        await s.execute(
                            text(
                                "INSERT INTO item_aliases (item_master_id, alias_norm, source) "
                                "VALUES (:id, :al, 'auto')"
                            ),
                            {"id": imid, "al": norm},
                        )

            await s.execute(
                text(
                    "INSERT INTO transaction_items "
                    "(transaction_id, item_master_id, name, qty, unit_price, subtotal) "
                    "VALUES (:txid, :imid, :name, :qty, :up, :sub)"
                ),
                {
                    "txid": tx_id,
                    "imid": imid,
                    "name": item.name,
                    "qty": item.qty,
                    "up": item.unit_price,
                    "sub": item.subtotal,
                },
            )
            await s.execute(
                text(
                    "UPDATE item_master SET last_unit_price = :up, "
                    "stock_qty = stock_qty + :qty WHERE id = :imid"
                ),
                {"up": item.unit_price, "qty": item.qty, "imid": imid},
            )
            previous = (
                (
                    await s.execute(
                        text(
                            "SELECT unit_price FROM price_history WHERE item_master_id = :i "
                            "AND occurred_on <= :d ORDER BY occurred_on DESC, created_at DESC "
                            "LIMIT 3"
                        ),
                        {"i": imid, "d": body.date},
                    )
                )
                .scalars()
                .all()
            )
            anomaly = evaluate_a02(
                item.unit_price,
                [int(x) for x in previous],
                item.name,
                body.merchant,
                event_key=f"A02:{receipt_id}:{imid}",
            )
            if anomaly is not None:
                new_id = (
                    await s.execute(
                        text(
                            "INSERT INTO anomalies (business_id, code, severity, transaction_id, "
                            "receipt_id, item_master_id, event_key, facts) VALUES (:bid, 'A02', "
                            ":sev, :tx, :rid, :im, :ek, CAST(:facts AS jsonb)) "
                            "ON CONFLICT ON CONSTRAINT anomalies_event_uq DO NOTHING "
                            "RETURNING id"
                        ),
                        {
                            "bid": bid,
                            "sev": anomaly.severity,
                            "tx": tx_id,
                            "rid": receipt_id,
                            "im": imid,
                            "ek": anomaly.event_key,
                            "facts": json.dumps(
                                {"summary": anomaly.summary, **jsonable(anomaly.facts)}
                            ),
                        },
                    )
                ).scalar_one_or_none()
                if new_id is not None:
                    anomaly_ids.append(str(new_id))
            await s.execute(
                text(
                    "INSERT INTO price_history (item_master_id, receipt_id, unit_price, "
                    "occurred_on) VALUES (:imid, :rid, :up, :occ)"
                ),
                {"imid": imid, "rid": receipt_id, "up": item.unit_price, "occ": body.date},
            )
            await s.execute(
                text(
                    "INSERT INTO stock_movements (item_master_id, delta, reason, "
                    "transaction_id, occurred_on) VALUES (:imid, :d, 'purchase', :txid, :occ)"
                ),
                {"imid": imid, "d": item.qty, "txid": tx_id, "occ": body.date},
            )
            stok_updated += 1
            hpp_updated += 1

        await s.execute(
            text(
                "UPDATE receipts SET status = 'confirmed', merchant = :m, "
                "merchant_norm = :mn, receipt_date = :rd, total = :tot, "
                "confirmed_at = :now WHERE id = :id"
            ),
            {
                "id": receipt_id,
                "m": body.merchant,
                "mn": normalize_name(body.merchant),
                "rd": body.date,
                "tot": body.total,
                "now": datetime.now(UTC),
            },
        )
        await apply_tx_to_daily_aggregate(
            s, bid, body.date, "expense", body.category_code, body.total, "usaha", sign=1
        )
        await touch_streak(s, bid, body.date)
        await bump_data_version(s, bid)

    return ReceiptConfirmOut(
        transaction_id=tx_id,
        impacts=ReceiptImpactsOut(
            stok_updated=stok_updated,
            hpp_updated=hpp_updated,
            anomalies=anomaly_ids,
        ),
    )


@router.delete("/{receipt_id}", status_code=status.HTTP_204_NO_CONTENT)
async def discard_receipt(
    receipt_id: UUID,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> None:
    async with tenant_session(bid) as s:
        row = (
            await s.execute(
                text(
                    "UPDATE receipts SET status = 'discarded', image_deleted_at = now() "
                    "WHERE id = :id RETURNING image_key"
                ),
                {"id": receipt_id},
            )
        ).first()
        if row is None:
            raise AppError(404, "RECEIPT_NOT_FOUND", "Struk tidak ditemukan.")
    if row.image_key:
        get_storage().delete(row.image_key)
