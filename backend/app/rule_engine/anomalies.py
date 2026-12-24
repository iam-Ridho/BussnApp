"""Deteksi anomali A01 (lonjakan pengeluaran kategori) dan A02 (kenaikan harga bahan) (PRD 3.9).

Python murni dengan Decimal, tanpa akses database. Pencocokan item antarstruk (trigram atau
pemetaan manual) dilakukan lapisan data; di sini hanya rumusnya.

Keputusan MVP: baseline A01 = rata-rata harian pada jendela sebelumnya (maks 28 hari, dimulai
paling awal dari catatan pertama) dikalikan 7, supaya tetap adil bila riwayat baru 3 sampai 5
minggu. Satu anomali A01 per kategori per minggu ISO (event_key), sehingga penandaan "wajar"
berlaku untuk kejadian itu saja.
"""

from collections.abc import Mapping, Sequence
from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import Decimal
from typing import Any

from app.rule_engine.display import number_display, percent_display, rupiah_display
from app.rule_engine.money import rupiah
from app.rule_engine.windows import Ledger

D = Decimal

DEFAULT_A01 = {"sedang": D("1.5"), "tinggi": D("2.0"), "min_hari_data": D(21)}
DEFAULT_A02 = {"sedang": D("0.15"), "tinggi": D("0.30"), "min_pembelian_sebelumnya": D(2)}


@dataclass(frozen=True)
class Anomaly:
    code: str  # 'A01' | 'A02'
    severity: str  # 'Sedang' | 'Tinggi'
    event_key: str
    trigger_value: Decimal
    summary: str
    facts: dict[str, Any] = field(default_factory=dict)


def median(values: Sequence[int]) -> Decimal:
    ordered = sorted(values)
    n = len(ordered)
    mid = n // 2
    if n % 2:
        return D(ordered[mid])
    return (D(ordered[mid - 1]) + D(ordered[mid])) / D(2)


def _severity(value: Decimal, sedang: Decimal, tinggi: Decimal) -> str | None:
    if value >= tinggi:
        return "Tinggi"
    if value >= sedang:
        return "Sedang"
    return None


def evaluate_a01(
    ledger: Ledger, as_of: date, params: Mapping[str, Decimal] | None = None
) -> list[Anomaly]:
    p = {**DEFAULT_A01, **(params or {})}
    if ledger.hari_data(None, as_of) < int(p["min_hari_data"]):
        return []
    first = ledger.first_day
    assert first is not None
    last_start = as_of - timedelta(days=6)
    base_end = as_of - timedelta(days=7)
    base_start = max(first, as_of - timedelta(days=34))
    base_days = (base_end - base_start).days + 1
    if base_days <= 0:
        return []
    last = ledger.totals(last_start, as_of).expense_by_category
    base = ledger.totals(base_start, base_end).expense_by_category
    iso = as_of.isocalendar()
    found: list[Anomaly] = []
    for cat in sorted(set(last) | set(base)):
        avg7 = D(base.get(cat, 0)) * D(7) / D(base_days)
        if avg7 <= 0:
            continue
        rasio = D(last.get(cat, 0)) / avg7
        sev = _severity(rasio, p["sedang"], p["tinggi"])
        if sev is None:
            continue
        label = cat.replace("_", " ")
        found.append(
            Anomaly(
                code="A01",
                severity=sev,
                event_key=f"A01:{cat}:{iso.year}-W{iso.week:02d}",
                trigger_value=rasio,
                summary=(
                    f"Pengeluaran {label} 7 hari terakhir {rupiah_display(last.get(cat, 0))} "
                    f"adalah {number_display(rasio, 1)} kali rata-rata mingguan sebelumnya "
                    f"({rupiah_display(rupiah(avg7))})."
                ),
                facts={
                    "kategori": cat,
                    "pengeluaran_7_hari": last.get(cat, 0),
                    "rata_rata_7_harian": rupiah(avg7),
                    "rasio": rasio,
                },
            )
        )
    return found


def evaluate_a02(
    new_unit_price: int,
    previous_prices: Sequence[int],
    item_name: str,
    merchant: str | None = None,
    event_key: str = "",
    params: Mapping[str, Decimal] | None = None,
) -> Anomaly | None:
    """`previous_prices`: harga satuan pembelian sebelumnya, terbaru dulu (maks 3 dipakai)."""
    p = {**DEFAULT_A02, **(params or {})}
    prev = list(previous_prices)[:3]
    if len(prev) < int(p["min_pembelian_sebelumnya"]):
        return None
    med = median(prev)
    if med <= 0:
        return None
    naik = D(new_unit_price) / med - 1
    sev = _severity(naik, p["sedang"], p["tinggi"])
    if sev is None:
        return None
    where = f" di {merchant}" if merchant else ""
    return Anomaly(
        code="A02",
        severity=sev,
        event_key=event_key or f"A02:{item_name}:{new_unit_price}",
        trigger_value=naik,
        summary=(
            f"Harga {item_name}{where} naik {percent_display(naik)}: "
            f"dari {rupiah_display(rupiah(med))} menjadi "
            f"{rupiah_display(new_unit_price)} per satuan."
        ),
        facts={
            "item": item_name,
            "toko": merchant,
            "harga_lama": rupiah(med),
            "harga_baru": new_unit_price,
            "kenaikan": naik,
        },
    )
