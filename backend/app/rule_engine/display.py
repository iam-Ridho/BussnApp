"""Format tampilan berbahasa Indonesia, dihitung oleh kode (PRD 4.2: `display` siap pakai).

Python murni dengan Decimal. Rp18.450.000, 11,2%, 8,4 poin persentase.
"""

from decimal import Decimal

from app.rule_engine.money import round_places


def _group(n: int) -> str:
    return f"{abs(n):,}".replace(",", ".")


def rupiah_display(n: int) -> str:
    return f"{'-' if n < 0 else ''}Rp{_group(n)}"


def number_display(x: Decimal, places: int = 1) -> str:
    r = round_places(x, places)
    s = f"{abs(r):,.{places}f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return f"-{s}" if r < 0 else s


def percent_display(ratio: Decimal, places: int = 1) -> str:
    """Rasio 0,112 -> '11,2%' (tanda negatif dipertahankan)."""
    return f"{number_display(ratio * 100, places)}%"


def points_display(delta_ratio: Decimal, places: int = 1) -> str:
    """Selisih rasio -> besar mutlak dalam poin persentase: '8,4 poin persentase'."""
    return f"{number_display(abs(delta_ratio) * 100, places)} poin persentase"


def months_display(months: Decimal | None) -> str:
    if months is None:
        return "tak terhingga"
    return f"{number_display(months, 1)} bulan"
