"""Endpoint katalog produk, bahan (item_master), dan stok (PRD C-01, C-02, 5.3)."""

from datetime import date, timedelta
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import text

from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.core.errors import AppError
from app.rule_engine.hpp import RecipeLineInput, compute_product_margin
from app.services.ledger import bump_data_version, normalize_name

router = APIRouter(tags=["catalog"])


class RecipeIn(BaseModel):
    item_master_id: UUID
    qty_per_unit: Decimal = Field(gt=0)


class ProductIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    price: int = Field(ge=0)
    kemasan_cost: int = Field(default=0, ge=0)
    recipe: list[RecipeIn] = Field(default_factory=list)


class RecipeLineOut(BaseModel):
    item_master_id: UUID
    canonical_name: str
    unit: str
    qty_per_unit: Decimal
    last_unit_price: int


class ProductOut(BaseModel):
    id: UUID
    name: str
    price: int
    kemasan_cost: int
    active: bool
    hpp: int
    margin_rp: int
    margin_pct: Decimal
    low_margin: bool
    recipe: list[RecipeLineOut] = Field(default_factory=list)


class ProductListOut(BaseModel):
    items: list[ProductOut]


class ItemMasterOut(BaseModel):
    id: UUID
    canonical_name: str
    unit: str
    last_unit_price: int
    stock_qty: Decimal
    min_stock: Decimal | None
    category_code: str | None


class ItemListOut(BaseModel):
    items: list[ItemMasterOut]


class ItemPatchIn(BaseModel):
    canonical_name: str | None = Field(default=None, min_length=1, max_length=120)
    unit: str | None = Field(default=None, min_length=1, max_length=32)
    min_stock: Decimal | None = Field(default=None, ge=0)
    alias_baru: str | None = Field(default=None, min_length=1, max_length=120)


class StockItemOut(BaseModel):
    id: UUID
    canonical_name: str
    unit: str
    stock_qty: Decimal
    days_cover: Decimal | None
    low: bool


class StockListOut(BaseModel):
    items: list[StockItemOut]


class StockAdjustIn(BaseModel):
    item_master_id: UUID
    delta: Decimal
    reason: Literal["opening", "purchase", "sale", "adjust"] = "adjust"


class StockMovementOut(BaseModel):
    id: UUID
    item_master_id: UUID
    delta: Decimal
    reason: str
    occurred_on: date


async def _product_out(s: object, p: object) -> ProductOut:
    recipes = (
        await s.execute(  # type: ignore[attr-defined]
            text(
                "SELECT r.item_master_id, im.canonical_name, im.unit, "
                "r.qty_per_unit, im.last_unit_price "
                "FROM recipes r JOIN item_master im ON im.id = r.item_master_id "
                "WHERE r.product_id = :pid ORDER BY im.canonical_name"
            ),
            {"pid": p.id},  # type: ignore[attr-defined]
        )
    ).all()
    margin = compute_product_margin(
        p.price,  # type: ignore[attr-defined]
        p.kemasan_cost,  # type: ignore[attr-defined]
        [RecipeLineInput(r.qty_per_unit, r.last_unit_price) for r in recipes],
    )
    return ProductOut(
        id=p.id,  # type: ignore[attr-defined]
        name=p.name,  # type: ignore[attr-defined]
        price=p.price,  # type: ignore[attr-defined]
        kemasan_cost=p.kemasan_cost,  # type: ignore[attr-defined]
        active=p.active,  # type: ignore[attr-defined]
        hpp=margin.hpp,
        margin_rp=margin.margin_rp,
        margin_pct=margin.margin_pct,
        low_margin=margin.low_margin,
        recipe=[
            RecipeLineOut(
                item_master_id=r.item_master_id,
                canonical_name=r.canonical_name,
                unit=r.unit,
                qty_per_unit=r.qty_per_unit,
                last_unit_price=r.last_unit_price,
            )
            for r in recipes
        ],
    )


@router.get("/products", response_model=ProductListOut)
async def list_products(bid: Annotated[UUID, Depends(get_current_business_id)]) -> ProductListOut:
    async with tenant_session(bid) as s:
        prods = (
            await s.execute(
                text(
                    "SELECT id, name, price, kemasan_cost, active FROM products "
                    "WHERE active = true ORDER BY name"
                )
            )
        ).all()
        items = [await _product_out(s, p) for p in prods]
    return ProductListOut(items=items)


@router.post("/products", response_model=ProductOut, status_code=status.HTTP_201_CREATED)
async def create_product(
    body: ProductIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ProductOut:
    async with tenant_session(bid) as s:
        p = (
            await s.execute(
                text(
                    "INSERT INTO products (business_id, name, price, kemasan_cost) "
                    "VALUES (:bid, :name, :price, :kemasan) "
                    "RETURNING id, name, price, kemasan_cost, active"
                ),
                {
                    "bid": bid,
                    "name": body.name,
                    "price": body.price,
                    "kemasan": body.kemasan_cost,
                },
            )
        ).one()
        for r in body.recipe:
            await s.execute(
                text(
                    "INSERT INTO recipes (product_id, item_master_id, qty_per_unit) "
                    "VALUES (:pid, :imid, :qty)"
                ),
                {"pid": p.id, "imid": r.item_master_id, "qty": r.qty_per_unit},
            )
        out = await _product_out(s, p)
        await bump_data_version(s, bid)
    return out


@router.put("/products/{product_id}", response_model=ProductOut)
async def update_product(
    product_id: UUID,
    body: ProductIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ProductOut:
    async with tenant_session(bid) as s:
        p = (
            await s.execute(
                text(
                    "UPDATE products SET name = :name, price = :price, kemasan_cost = :kemasan "
                    "WHERE id = :pid AND active = true "
                    "RETURNING id, name, price, kemasan_cost, active"
                ),
                {
                    "pid": product_id,
                    "name": body.name,
                    "price": body.price,
                    "kemasan": body.kemasan_cost,
                },
            )
        ).first()
        if p is None:
            raise AppError(404, "PRODUCT_NOT_FOUND", "Produk tidak ditemukan.")

        await s.execute(text("DELETE FROM recipes WHERE product_id = :pid"), {"pid": product_id})
        for r in body.recipe:
            await s.execute(
                text(
                    "INSERT INTO recipes (product_id, item_master_id, qty_per_unit) "
                    "VALUES (:pid, :imid, :qty)"
                ),
                {"pid": product_id, "imid": r.item_master_id, "qty": r.qty_per_unit},
            )
        out = await _product_out(s, p)
        await bump_data_version(s, bid)
    return out


@router.delete("/products/{product_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_product(
    product_id: UUID,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> None:
    async with tenant_session(bid) as s:
        res = await s.execute(
            text(
                "UPDATE products SET active = false WHERE id = :pid AND active = true RETURNING id"
            ),
            {"pid": product_id},
        )
        if res.first() is None:
            raise AppError(404, "PRODUCT_NOT_FOUND", "Produk tidak ditemukan.")
        await bump_data_version(s, bid)


@router.get("/items", response_model=ItemListOut)
async def list_items(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    q: str | None = Query(default=None),
) -> ItemListOut:
    async with tenant_session(bid) as s:
        if q:
            rows = (
                await s.execute(
                    text(
                        "SELECT id, canonical_name, unit, last_unit_price, stock_qty, "
                        "min_stock, category_code FROM item_master "
                        "WHERE lower(canonical_name) LIKE :pat ORDER BY canonical_name"
                    ),
                    {"pat": f"%{q.strip().lower()}%"},
                )
            ).all()
        else:
            rows = (
                await s.execute(
                    text(
                        "SELECT id, canonical_name, unit, last_unit_price, stock_qty, "
                        "min_stock, category_code FROM item_master ORDER BY canonical_name"
                    )
                )
            ).all()
    return ItemListOut(
        items=[
            ItemMasterOut(
                id=r.id,
                canonical_name=r.canonical_name,
                unit=r.unit,
                last_unit_price=r.last_unit_price,
                stock_qty=r.stock_qty,
                min_stock=r.min_stock,
                category_code=r.category_code,
            )
            for r in rows
        ]
    )


@router.patch("/items/{item_id}", response_model=ItemMasterOut)
async def patch_item(
    item_id: UUID,
    body: ItemPatchIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ItemMasterOut:
    async with tenant_session(bid) as s:
        old = (
            await s.execute(
                text("SELECT id, canonical_name, unit, min_stock FROM item_master WHERE id = :id"),
                {"id": item_id},
            )
        ).first()
        if old is None:
            raise AppError(404, "ITEM_NOT_FOUND", "Bahan tidak ditemukan.")

        r = (
            await s.execute(
                text(
                    "UPDATE item_master SET canonical_name = :cn, unit = :unit, min_stock = :ms "
                    "WHERE id = :id "
                    "RETURNING id, canonical_name, unit, last_unit_price, stock_qty, "
                    "min_stock, category_code"
                ),
                {
                    "id": item_id,
                    "cn": body.canonical_name or old.canonical_name,
                    "unit": body.unit or old.unit,
                    "ms": body.min_stock if body.min_stock is not None else old.min_stock,
                },
            )
        ).one()
        if body.alias_baru:
            await s.execute(
                text(
                    "INSERT INTO item_aliases (item_master_id, alias_norm, source) "
                    "VALUES (:id, :al, 'manual')"
                ),
                {"id": item_id, "al": normalize_name(body.alias_baru)},
            )
        await bump_data_version(s, bid)

    return ItemMasterOut(
        id=r.id,
        canonical_name=r.canonical_name,
        unit=r.unit,
        last_unit_price=r.last_unit_price,
        stock_qty=r.stock_qty,
        min_stock=r.min_stock,
        category_code=r.category_code,
    )


@router.get("/stock", response_model=StockListOut)
async def get_stock(bid: Annotated[UUID, Depends(get_current_business_id)]) -> StockListOut:
    since_14d = date.today() - timedelta(days=14)
    async with tenant_session(bid) as s:
        items = (
            await s.execute(
                text(
                    "SELECT id, canonical_name, unit, stock_qty, min_stock "
                    "FROM item_master ORDER BY canonical_name"
                )
            )
        ).all()
        usage_rows = (
            await s.execute(
                text(
                    "SELECT item_master_id, coalesce(sum(-delta), 0) AS total_out "
                    "FROM stock_movements "
                    "WHERE reason = 'sale' AND occurred_on >= :since AND delta < 0 "
                    "GROUP BY item_master_id"
                ),
                {"since": since_14d},
            )
        ).all()

    usage_map = {r.item_master_id: Decimal(r.total_out) for r in usage_rows}
    out: list[StockItemOut] = []
    for it in items:
        avg_daily = usage_map.get(it.id, Decimal(0)) / Decimal(14)
        days_cover: Decimal | None = None
        if avg_daily > 0:
            days_cover = (Decimal(it.stock_qty) / avg_daily).quantize(Decimal("0.1"))
        is_low = False
        if it.min_stock is not None and Decimal(it.stock_qty) <= Decimal(it.min_stock):
            is_low = True
        elif avg_daily > 0 and Decimal(it.stock_qty) <= avg_daily * Decimal(3):
            is_low = True
        out.append(
            StockItemOut(
                id=it.id,
                canonical_name=it.canonical_name,
                unit=it.unit,
                stock_qty=it.stock_qty,
                days_cover=days_cover,
                low=is_low,
            )
        )
    return StockListOut(items=out)


@router.post("/stock/adjust", response_model=StockMovementOut, status_code=status.HTTP_201_CREATED)
async def adjust_stock(
    body: StockAdjustIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> StockMovementOut:
    today = date.today()
    async with tenant_session(bid) as s:
        it = (
            await s.execute(
                text("SELECT id FROM item_master WHERE id = :id"),
                {"id": body.item_master_id},
            )
        ).first()
        if it is None:
            raise AppError(404, "ITEM_NOT_FOUND", "Bahan tidak ditemukan.")

        await s.execute(
            text("UPDATE item_master SET stock_qty = stock_qty + :d WHERE id = :id"),
            {"d": body.delta, "id": body.item_master_id},
        )
        mv = (
            await s.execute(
                text(
                    "INSERT INTO stock_movements (item_master_id, delta, reason, occurred_on) "
                    "VALUES (:id, :d, :r, :occ) "
                    "RETURNING id, item_master_id, delta, reason, occurred_on"
                ),
                {"id": body.item_master_id, "d": body.delta, "r": body.reason, "occ": today},
            )
        ).one()
        await bump_data_version(s, bid)

    return StockMovementOut(
        id=mv.id,
        item_master_id=mv.item_master_id,
        delta=mv.delta,
        reason=mv.reason,
        occurred_on=mv.occurred_on,
    )
