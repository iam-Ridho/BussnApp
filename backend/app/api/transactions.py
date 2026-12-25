"""Endpoint transaksi, tag massal, penjualan cepat, dan rekap harian (PRD B2-01..B2-05, 5.3)."""

from datetime import UTC, date, datetime
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import text

from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.core.errors import AppError
from app.rule_engine.hpp import RecipeLineInput, compute_product_margin
from app.services.ledger import (
    apply_tx_to_daily_aggregate,
    bump_data_version,
    insert_or_none,
    touch_streak,
)

router = APIRouter(tags=["transactions"])


class TxCreateIn(BaseModel):
    client_uuid: UUID
    type: Literal["sale", "expense", "capital_in", "asset_purchase", "debt_payment"]
    category_code: str | None = None
    amount: int = Field(gt=0)
    occurred_on: date
    account_id: UUID | None = None
    tag: Literal["usaha", "pribadi", "belum_ditag"] = "usaha"
    source: Literal["receipt", "bank_import", "quick_sale", "manual", "daily_recap"] = "manual"
    note: str | None = Field(default=None, max_length=200)


class TxOut(BaseModel):
    id: UUID
    account_id: UUID
    type: str
    category_code: str | None
    amount: int
    occurred_on: date
    tag: str
    source: str
    client_uuid: UUID
    note: str | None
    created_at: datetime


class MetaOut(BaseModel):
    data_version: int


class TxCreateOut(BaseModel):
    transaction: TxOut
    meta: MetaOut


class TxListOut(BaseModel):
    items: list[TxOut]
    next_cursor: str | None


class TxPatchIn(BaseModel):
    category_code: str | None = None
    amount: int | None = Field(default=None, gt=0)
    occurred_on: date | None = None
    tag: Literal["usaha", "pribadi", "belum_ditag"] | None = None
    note: str | None = Field(default=None, max_length=200)


class BulkTagRule(BaseModel):
    description_contains: str = Field(min_length=1, max_length=100)


class BulkTagIn(BaseModel):
    ids: list[UUID] = Field(default_factory=list, max_length=200)
    rule: BulkTagRule | None = None
    tag: Literal["usaha", "pribadi", "belum_ditag"]


class BulkTagOut(BaseModel):
    updated: int
    meta: MetaOut


class QuickSaleItemIn(BaseModel):
    product_id: UUID
    qty: Decimal = Field(gt=0)


class QuickSaleIn(BaseModel):
    client_uuid: UUID
    amount: int | None = Field(default=None, gt=0)
    items: list[QuickSaleItemIn] = Field(default_factory=list)
    occurred_at: date | None = None
    account_id: UUID | None = None


class DailyRecapIn(BaseModel):
    recap_date: date
    total: int = Field(ge=0)


class DailyRecapOut(BaseModel):
    added_amount: int
    transaction_id: UUID | None
    meta: MetaOut


def _row_to_tx(r: object) -> TxOut:
    return TxOut(
        id=r.id,  # type: ignore[attr-defined]
        account_id=r.account_id,  # type: ignore[attr-defined]
        type=r.type,  # type: ignore[attr-defined]
        category_code=r.category_code,  # type: ignore[attr-defined]
        amount=r.amount,  # type: ignore[attr-defined]
        occurred_on=r.occurred_on,  # type: ignore[attr-defined]
        tag=r.tag,  # type: ignore[attr-defined]
        source=r.source,  # type: ignore[attr-defined]
        client_uuid=r.client_uuid,  # type: ignore[attr-defined]
        note=r.note,  # type: ignore[attr-defined]
        created_at=r.created_at,  # type: ignore[attr-defined]
    )


async def _default_account_id(s: object, bid: UUID, account_id: UUID | None) -> UUID:
    if account_id is not None:
        return account_id
    row = (
        await s.execute(  # type: ignore[attr-defined]
            text("SELECT id FROM accounts WHERE business_id = :bid ORDER BY created_at LIMIT 1"),
            {"bid": bid},
        )
    ).first()
    if row is None:
        raise AppError(422, "ACCOUNT_REQUIRED", "Akun kas belum tersedia. Lengkapi profil usaha.")
    return row.id


async def _replay_if_exists(s: object, bid: UUID, client_uuid: UUID) -> "TxCreateOut | None":
    """Jawaban idempoten: bila client_uuid sudah tercatat, kembalikan transaksi yang sama."""
    existing = (
        await s.execute(  # type: ignore[attr-defined]
            text(
                "SELECT id, account_id, type, category_code, amount, occurred_on, "
                "tag, source, client_uuid, note, created_at "
                "FROM transactions WHERE business_id = :bid AND client_uuid = :cu"
            ),
            {"bid": bid, "cu": client_uuid},
        )
    ).first()
    if existing is None:
        return None
    dv = (
        await s.execute(  # type: ignore[attr-defined]
            text("SELECT data_version FROM businesses WHERE id = :bid"), {"bid": bid}
        )
    ).scalar_one()
    return TxCreateOut(transaction=_row_to_tx(existing), meta=MetaOut(data_version=dv))


@router.post("/transactions", response_model=TxCreateOut, status_code=status.HTTP_201_CREATED)
async def create_transaction(
    body: TxCreateIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> TxCreateOut:
    async with tenant_session(bid) as s:
        replay = await _replay_if_exists(s, bid, body.client_uuid)
        if replay is not None:
            return replay

        acc_id = await _default_account_id(s, bid, body.account_id)
        row = await insert_or_none(
            s,
            text(
                "INSERT INTO transactions "
                "(business_id, account_id, type, category_code, amount, occurred_on, "
                "tag, source, client_uuid, note) "
                "VALUES (:bid, :aid, :type, :cat, :amt, :occ, :tag, :src, :cu, :note) "
                "RETURNING id, account_id, type, category_code, amount, occurred_on, "
                "tag, source, client_uuid, note, created_at"
            ),
            {
                "bid": bid,
                "aid": acc_id,
                "type": body.type,
                "cat": body.category_code,
                "amt": body.amount,
                "occ": body.occurred_on,
                "tag": body.tag,
                "src": body.source,
                "cu": body.client_uuid,
                "note": body.note,
            },
        )
        if row is None:  # balapan: permintaan lain dengan client_uuid sama menang
            replay = await _replay_if_exists(s, bid, body.client_uuid)
            assert replay is not None
            return replay
        await apply_tx_to_daily_aggregate(
            s, bid, body.occurred_on, body.type, body.category_code, body.amount, body.tag, sign=1
        )
        await touch_streak(s, bid, body.occurred_on)
        dv = await bump_data_version(s, bid)

    return TxCreateOut(transaction=_row_to_tx(row), meta=MetaOut(data_version=dv))


@router.get("/transactions", response_model=TxListOut)
async def list_transactions(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    from_date: Annotated[date | None, Query(alias="from")] = None,
    to_date: Annotated[date | None, Query(alias="to")] = None,
    tx_type: Annotated[str | None, Query(alias="type")] = None,
    tag: str | None = None,
    cursor: int = Query(default=0, ge=0),
    limit: int = Query(default=50, ge=1, le=100),
) -> TxListOut:
    clauses = ["deleted_at IS NULL"]
    params: dict[str, object] = {"limit": limit + 1, "offset": cursor}
    if from_date is not None:
        clauses.append("occurred_on >= :from_d")
        params["from_d"] = from_date
    if to_date is not None:
        clauses.append("occurred_on <= :to_d")
        params["to_d"] = to_date
    if tx_type is not None:
        clauses.append("type = :tx_type")
        params["tx_type"] = tx_type
    if tag is not None:
        clauses.append("tag = :tag")
        params["tag"] = tag

    where_sql = " AND ".join(clauses)
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    f"SELECT id, account_id, type, category_code, amount, occurred_on, "
                    f"tag, source, client_uuid, note, created_at "
                    f"FROM transactions WHERE {where_sql} "
                    f"ORDER BY occurred_on DESC, created_at DESC LIMIT :limit OFFSET :offset"
                ),
                params,
            )
        ).all()

    has_more = len(rows) > limit
    items = [_row_to_tx(r) for r in rows[:limit]]
    next_cursor = str(cursor + limit) if has_more else None
    return TxListOut(items=items, next_cursor=next_cursor)


@router.patch("/transactions/{tx_id}", response_model=TxCreateOut)
async def patch_transaction(
    tx_id: UUID,
    body: TxPatchIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> TxCreateOut:
    async with tenant_session(bid) as s:
        old = (
            await s.execute(
                text(
                    "SELECT id, account_id, type, category_code, amount, occurred_on, "
                    "tag, source, client_uuid, note, created_at "
                    "FROM transactions WHERE id = :id AND deleted_at IS NULL"
                ),
                {"id": tx_id},
            )
        ).first()
        if old is None:
            raise AppError(404, "TRANSACTION_NOT_FOUND", "Transaksi tidak ditemukan.")

        new_cat = body.category_code if body.category_code is not None else old.category_code
        new_amt = body.amount if body.amount is not None else old.amount
        new_occ = body.occurred_on if body.occurred_on is not None else old.occurred_on
        new_tag = body.tag if body.tag is not None else old.tag
        new_note = body.note if body.note is not None else old.note

        await apply_tx_to_daily_aggregate(
            s, bid, old.occurred_on, old.type, old.category_code, old.amount, old.tag, sign=-1
        )
        row = (
            await s.execute(
                text(
                    "UPDATE transactions SET category_code = :cat, amount = :amt, "
                    "occurred_on = :occ, tag = :tag, note = :note "
                    "WHERE id = :id "
                    "RETURNING id, account_id, type, category_code, amount, occurred_on, "
                    "tag, source, client_uuid, note, created_at"
                ),
                {
                    "id": tx_id,
                    "cat": new_cat,
                    "amt": new_amt,
                    "occ": new_occ,
                    "tag": new_tag,
                    "note": new_note,
                },
            )
        ).one()
        await apply_tx_to_daily_aggregate(
            s, bid, row.occurred_on, row.type, row.category_code, row.amount, row.tag, sign=1
        )
        dv = await bump_data_version(s, bid)

    return TxCreateOut(transaction=_row_to_tx(row), meta=MetaOut(data_version=dv))


@router.delete("/transactions/{tx_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_transaction(
    tx_id: UUID,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> None:
    async with tenant_session(bid) as s:
        old = (
            await s.execute(
                text(
                    "UPDATE transactions SET deleted_at = :now "
                    "WHERE id = :id AND deleted_at IS NULL "
                    "RETURNING type, category_code, amount, occurred_on, tag"
                ),
                {"now": datetime.now(UTC), "id": tx_id},
            )
        ).first()
        if old is None:
            raise AppError(404, "TRANSACTION_NOT_FOUND", "Transaksi tidak ditemukan.")
        await apply_tx_to_daily_aggregate(
            s, bid, old.occurred_on, old.type, old.category_code, old.amount, old.tag, sign=-1
        )
        await bump_data_version(s, bid)


@router.post("/transactions/bulk-tag", response_model=BulkTagOut)
async def bulk_tag(
    body: BulkTagIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> BulkTagOut:
    if not body.ids and body.rule is None:
        raise AppError(422, "VALIDATION_ERROR", "Pilih ids atau aturan deskripsi.")

    async with tenant_session(bid) as s:
        if body.ids:
            rows = (
                await s.execute(
                    text(
                        "SELECT id, type, category_code, amount, occurred_on, tag "
                        "FROM transactions WHERE id = ANY(:ids) AND deleted_at IS NULL"
                    ),
                    {"ids": body.ids},
                )
            ).all()
        else:
            assert body.rule is not None
            rows = (
                await s.execute(
                    text(
                        "SELECT id, type, category_code, amount, occurred_on, tag "
                        "FROM transactions "
                        "WHERE deleted_at IS NULL AND lower(coalesce(note, '')) LIKE :pat "
                        "LIMIT 200"
                    ),
                    {"pat": f"%{body.rule.description_contains.lower()}%"},
                )
            ).all()

        updated = 0
        for r in rows:
            if r.tag == body.tag:
                continue
            await apply_tx_to_daily_aggregate(
                s, bid, r.occurred_on, r.type, r.category_code, r.amount, r.tag, sign=-1
            )
            await s.execute(
                text("UPDATE transactions SET tag = :tag WHERE id = :id"),
                {"tag": body.tag, "id": r.id},
            )
            await apply_tx_to_daily_aggregate(
                s, bid, r.occurred_on, r.type, r.category_code, r.amount, body.tag, sign=1
            )
            updated += 1

        dv = await bump_data_version(s, bid)

    return BulkTagOut(updated=updated, meta=MetaOut(data_version=dv))


@router.post("/sales/quick", response_model=TxCreateOut, status_code=status.HTTP_201_CREATED)
async def quick_sale(
    body: QuickSaleIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> TxCreateOut:
    if body.amount is None and not body.items:
        raise AppError(422, "VALIDATION_ERROR", "Isi nominal atau pilih produk katalog.")

    occurred_on = body.occurred_at or date.today()
    async with tenant_session(bid) as s:
        replay = await _replay_if_exists(s, bid, body.client_uuid)
        if replay is not None:
            return replay

        acc_id = await _default_account_id(s, bid, body.account_id)
        item_records: list[dict[str, object]] = []
        total_amount = body.amount or 0

        if body.items:
            computed_total = 0
            for item in body.items:
                prod = (
                    await s.execute(
                        text("SELECT id, name, price, kemasan_cost FROM products WHERE id = :pid"),
                        {"pid": item.product_id},
                    )
                ).first()
                if prod is None:
                    raise AppError(404, "PRODUCT_NOT_FOUND", "Produk tidak ditemukan.")
                recipes = (
                    await s.execute(
                        text(
                            "SELECT r.item_master_id, r.qty_per_unit, im.last_unit_price "
                            "FROM recipes r JOIN item_master im ON im.id = r.item_master_id "
                            "WHERE r.product_id = :pid"
                        ),
                        {"pid": prod.id},
                    )
                ).all()
                margin = compute_product_margin(
                    prod.price,
                    prod.kemasan_cost,
                    [RecipeLineInput(r.qty_per_unit, r.last_unit_price) for r in recipes],
                )
                subtotal = int(Decimal(prod.price) * item.qty)
                computed_total += subtotal
                item_records.append(
                    {
                        "product_id": prod.id,
                        "name": prod.name,
                        "qty": item.qty,
                        "unit_price": prod.price,
                        "subtotal": subtotal,
                        "hpp_snapshot": margin.hpp,
                        "recipes": recipes,
                    }
                )
            if body.amount is None:
                total_amount = computed_total

        row = await insert_or_none(
            s,
            text(
                "INSERT INTO transactions "
                "(business_id, account_id, type, amount, occurred_on, tag, source, "
                "client_uuid) "
                "VALUES (:bid, :aid, 'sale', :amt, :occ, 'usaha', 'quick_sale', :cu) "
                "RETURNING id, account_id, type, category_code, amount, occurred_on, "
                "tag, source, client_uuid, note, created_at"
            ),
            {
                "bid": bid,
                "aid": acc_id,
                "amt": total_amount,
                "occ": occurred_on,
                "cu": body.client_uuid,
            },
        )
        if row is None:  # balapan: permintaan lain dengan client_uuid sama menang
            replay = await _replay_if_exists(s, bid, body.client_uuid)
            assert replay is not None
            return replay

        for rec in item_records:
            await s.execute(
                text(
                    "INSERT INTO transaction_items "
                    "(transaction_id, product_id, name, qty, unit_price, subtotal, hpp_snapshot) "
                    "VALUES (:txid, :pid, :name, :qty, :up, :sub, :hpp)"
                ),
                {
                    "txid": row.id,
                    "pid": rec["product_id"],
                    "name": rec["name"],
                    "qty": rec["qty"],
                    "up": rec["unit_price"],
                    "sub": rec["subtotal"],
                    "hpp": rec["hpp_snapshot"],
                },
            )
            for r in rec["recipes"]:  # type: ignore[attr-defined]
                delta = -(r.qty_per_unit * rec["qty"])  # type: ignore[operator]
                await s.execute(
                    text("UPDATE item_master SET stock_qty = stock_qty + :d WHERE id = :imid"),
                    {"d": delta, "imid": r.item_master_id},
                )
                await s.execute(
                    text(
                        "INSERT INTO stock_movements "
                        "(item_master_id, delta, reason, transaction_id, occurred_on) "
                        "VALUES (:imid, :d, 'sale', :txid, :occ)"
                    ),
                    {"imid": r.item_master_id, "d": delta, "txid": row.id, "occ": occurred_on},
                )

        await apply_tx_to_daily_aggregate(
            s, bid, occurred_on, "sale", None, total_amount, "usaha", sign=1
        )
        await touch_streak(s, bid, occurred_on)
        dv = await bump_data_version(s, bid)

    return TxCreateOut(transaction=_row_to_tx(row), meta=MetaOut(data_version=dv))


@router.post(
    "/sales/daily-recap", response_model=DailyRecapOut, status_code=status.HTTP_201_CREATED
)
async def daily_recap(
    body: DailyRecapIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> DailyRecapOut:
    """Rekap harian hanya menambah selisih positif terhadap penjualan per transaksi (PRD B2-02)."""
    async with tenant_session(bid) as s:
        existing_per_tx = (
            await s.execute(
                text(
                    "SELECT coalesce(sum(amount), 0) FROM transactions "
                    "WHERE occurred_on = :d AND type = 'sale' AND tag = 'usaha' "
                    "AND source <> 'daily_recap' AND deleted_at IS NULL"
                ),
                {"d": body.recap_date},
            )
        ).scalar_one()

        added = max(0, body.total - int(existing_per_tx))
        old_recap = (
            await s.execute(
                text("SELECT id, transaction_id FROM daily_recaps WHERE recap_date = :d"),
                {"d": body.recap_date},
            )
        ).first()

        tx_id: UUID | None = old_recap.transaction_id if old_recap else None
        if tx_id is not None:
            old_tx = (
                await s.execute(
                    text("SELECT amount FROM transactions WHERE id = :id AND deleted_at IS NULL"),
                    {"id": tx_id},
                )
            ).first()
            if old_tx is not None:
                await apply_tx_to_daily_aggregate(
                    s, bid, body.recap_date, "sale", None, old_tx.amount, "usaha", sign=-1
                )
                if added > 0:
                    await s.execute(
                        text("UPDATE transactions SET amount = :amt WHERE id = :id"),
                        {"amt": added, "id": tx_id},
                    )
                    await apply_tx_to_daily_aggregate(
                        s, bid, body.recap_date, "sale", None, added, "usaha", sign=1
                    )
                else:
                    await s.execute(
                        text("UPDATE transactions SET deleted_at = :now WHERE id = :id"),
                        {"now": datetime.now(UTC), "id": tx_id},
                    )
                    tx_id = None

        if tx_id is None and added > 0:
            acc_id = await _default_account_id(s, bid, None)
            tx_id = (
                await s.execute(
                    text(
                        "INSERT INTO transactions "
                        "(business_id, account_id, type, amount, occurred_on, tag, source, "
                        "client_uuid) VALUES "
                        "(:bid, :aid, 'sale', :amt, :occ, 'usaha', 'daily_recap', :cu) "
                        "RETURNING id"
                    ),
                    {
                        "bid": bid,
                        "aid": acc_id,
                        "amt": added,
                        "occ": body.recap_date,
                        "cu": uuid4(),
                    },
                )
            ).scalar_one()
            await apply_tx_to_daily_aggregate(
                s, bid, body.recap_date, "sale", None, added, "usaha", sign=1
            )

        await s.execute(
            text(
                "INSERT INTO daily_recaps (business_id, recap_date, total, transaction_id) "
                "VALUES (:bid, :d, :tot, :txid) "
                "ON CONFLICT (business_id, recap_date) DO UPDATE SET "
                "total = EXCLUDED.total, transaction_id = EXCLUDED.transaction_id"
            ),
            {"bid": bid, "d": body.recap_date, "tot": body.total, "txid": tx_id},
        )
        await touch_streak(s, bid, body.recap_date)
        dv = await bump_data_version(s, bid)

    return DailyRecapOut(added_amount=added, transaction_id=tx_id, meta=MetaOut(data_version=dv))
