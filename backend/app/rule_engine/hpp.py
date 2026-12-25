"""Perhitungan HPP dan margin produk (PRD 3.4, C-01).

Python murni dengan Decimal, tanpa float, tanpa akses database.
"""

from dataclasses import dataclass
from decimal import ROUND_HALF_UP, Decimal


@dataclass(frozen=True)
class RecipeLineInput:
    qty_per_unit: Decimal
    last_unit_price: int


@dataclass(frozen=True)
class ProductMarginResult:
    hpp: int
    margin_rp: int
    margin_pct: Decimal
    low_margin: bool


def compute_product_margin(
    price: int,
    kemasan_cost: int,
    recipe_lines: list[RecipeLineInput],
) -> ProductMarginResult:
    bahan_cost = sum(
        (line.qty_per_unit * Decimal(line.last_unit_price) for line in recipe_lines),
        start=Decimal(0),
    )
    hpp_dec = bahan_cost + Decimal(kemasan_cost)
    hpp = int(hpp_dec.quantize(Decimal("1"), rounding=ROUND_HALF_UP))
    margin_rp = price - hpp
    if price <= 0:
        margin_pct = Decimal(0)
    else:
        margin_pct = (Decimal(margin_rp) / Decimal(price) * Decimal(100)).quantize(
            Decimal("0.01"),
            rounding=ROUND_HALF_UP,
        )
    return ProductMarginResult(
        hpp=hpp,
        margin_rp=margin_rp,
        margin_pct=margin_pct,
        low_margin=margin_pct < Decimal("20"),
    )
