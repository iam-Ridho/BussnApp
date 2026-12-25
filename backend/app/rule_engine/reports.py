"""Laporan keuangan otomatis (PRD 3.5, Modul D): Laba Rugi, Arus Kas, Neraca, Tren.

Python murni dengan Decimal, tanpa float dan tanpa akses database.

Keputusan MVP yang tidak dinyatakan eksplisit di PRD:
- Metode HPP katalog dipakai jika porsi penjualan terhubung katalog >= 60% dan > 0. Penjualan
  non-katalog memakai rasio HPP katalog rata-rata (hpp katalog / penjualan katalog).
- Omzet 0 -> GM dan NM bernilai None (tidak terdefinisi), bukan 0.
- Runway tidak pernah negatif: saldo kas <= 0 dengan burn > 0 menghasilkan 0 bulan.
- Margin pada grafik tren = (omzet - total pengeluaran) / omzet, None bila omzet 0.
"""

from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal

from app.rule_engine.money import ONE, ZERO, rupiah
from app.rule_engine.windows import HPP_CATEGORIES, Ledger, PeriodTotals

CATALOG_THRESHOLD = Decimal("0.6")
HPP_LABEL_PEMBELIAN = "HPP estimasi dari pembelian bahan"
HPP_LABEL_KATALOG = "HPP dari katalog produk"
RUNWAY_WINDOW_DAYS = 30


@dataclass(frozen=True)
class HppResult:
    hpp: int
    method: str  # 'katalog' | 'pembelian'
    label: str
    catalog_share: Decimal  # porsi penjualan terhubung katalog (0..1)


def compute_hpp(t: PeriodTotals) -> HppResult:
    share = ZERO
    if t.sale > 0:
        share = Decimal(min(t.catalog_sales, t.sale)) / Decimal(t.sale)
    if t.sale > 0 and share >= CATALOG_THRESHOLD and t.catalog_sales > 0:
        catalog_sales = min(t.catalog_sales, t.sale)
        hpp_dec = t.catalog_hpp + (t.catalog_hpp / Decimal(catalog_sales)) * Decimal(
            t.sale - catalog_sales
        )
        return HppResult(rupiah(hpp_dec), "katalog", HPP_LABEL_KATALOG, share)
    return HppResult(t.purchases_hpp, "pembelian", HPP_LABEL_PEMBELIAN, share)


@dataclass(frozen=True)
class ProfitLoss:
    omzet: int
    hpp: int
    hpp_method: str
    hpp_label: str
    laba_kotor: int
    opex_by_category: dict[str, int]
    opex_total: int
    laba_operasional: int
    gm: Decimal | None
    nm: Decimal | None


def profit_loss(t: PeriodTotals) -> ProfitLoss:
    h = compute_hpp(t)
    opex_by_cat = {
        k: v for k, v in sorted(t.expense_by_category.items()) if k not in HPP_CATEGORIES
    }
    opex = sum(opex_by_cat.values())
    laba_kotor = t.sale - h.hpp
    laba_op = laba_kotor - opex
    gm = Decimal(laba_kotor) / Decimal(t.sale) if t.sale > 0 else None
    nm = Decimal(laba_op) / Decimal(t.sale) if t.sale > 0 else None
    return ProfitLoss(
        omzet=t.sale,
        hpp=h.hpp,
        hpp_method=h.method,
        hpp_label=h.label,
        laba_kotor=laba_kotor,
        opex_by_category=opex_by_cat,
        opex_total=opex,
        laba_operasional=laba_op,
        gm=gm,
        nm=nm,
    )


@dataclass(frozen=True)
class CashFlow:
    kas_masuk: int
    kas_keluar: int
    arus_bersih: int
    saldo_akhir: int
    burn_bulanan: int
    runway_bulan: Decimal | None  # None = tak terhingga


def cash_balance(opening_cash: int, cumulative: PeriodTotals) -> int:
    """Saldo Kas = saldo awal + kas masuk - kas keluar sejak awal (PRD 3.5)."""
    return (
        opening_cash
        + cumulative.sale
        + cumulative.capital_in
        - cumulative.expense
        - cumulative.asset_purchase
        - cumulative.debt_payment
    )


def burn_and_runway(ledger: Ledger, as_of: date, saldo_kas: int) -> tuple[Decimal, Decimal | None]:
    """BurnBulanan = 30 x sum(expense + debt_payment)_W / hari_W; W = min(30, hari sejak awal + 1).

    Pembelian aset tidak dihitung. Burn 0 -> Runway None (tak terhingga)."""
    days_w = ledger.window_days(as_of, RUNWAY_WINDOW_DAYS)
    if days_w <= 0:
        return ZERO, None
    w = ledger.totals(as_of - timedelta(days=days_w - 1), as_of)
    burn = Decimal(RUNWAY_WINDOW_DAYS) * Decimal(w.expense + w.debt_payment) / Decimal(days_w)
    if burn == 0:
        return ZERO, None
    runway = max(ZERO, Decimal(saldo_kas) / burn)
    return burn, runway


def cash_flow(ledger: Ledger, start: date, end: date, opening_cash: int) -> CashFlow:
    period = ledger.totals(start, end)
    cumulative = ledger.totals(None, end)
    kas_masuk = period.sale + period.capital_in
    kas_keluar = period.expense + period.asset_purchase + period.debt_payment
    saldo = cash_balance(opening_cash, cumulative)
    burn, runway = burn_and_runway(ledger, end, saldo)
    return CashFlow(
        kas_masuk=kas_masuk,
        kas_keluar=kas_keluar,
        arus_bersih=kas_masuk - kas_keluar,
        saldo_akhir=saldo,
        burn_bulanan=rupiah(burn),
        runway_bulan=runway,
    )


@dataclass(frozen=True)
class BalanceSheet:
    kas: int
    stok: int
    tetap: int
    aset: int
    utang: int
    modal: int


def balance_sheet(
    opening_cash: int,
    setup_assets: int,
    setup_debt_remaining: int,
    stock_value: int,
    cumulative: PeriodTotals,
) -> BalanceSheet:
    """Neraca sederhana tanpa penyusutan (PRD 3.5).

    Aset = kas + stok + aset tetap (setup + asset_purchase). Utang = sisa utang setup - cicilan
    tercatat (minimum 0). Modal = Aset - Utang."""
    kas = cash_balance(opening_cash, cumulative)
    tetap = setup_assets + cumulative.asset_purchase
    aset = kas + stock_value + tetap
    utang = max(0, setup_debt_remaining - cumulative.debt_payment)
    return BalanceSheet(
        kas=kas, stok=stock_value, tetap=tetap, aset=aset, utang=utang, modal=aset - utang
    )


@dataclass(frozen=True)
class TrendPoint:
    date: date
    omzet: int
    pengeluaran: int
    margin: Decimal | None


@dataclass(frozen=True)
class Trend:
    granularity: str  # 'daily' | 'weekly' | 'monthly'
    start: date
    end: date
    series: tuple[TrendPoint, ...]


def _month_start(d: date) -> date:
    return d.replace(day=1)


def _add_months(d: date, n: int) -> date:
    idx = d.year * 12 + (d.month - 1) + n
    return date(idx // 12, idx % 12 + 1, 1)


def trend_range(range_key: str, today: date) -> tuple[str, date]:
    """Granularitas dan tanggal mulai: harian (30d, 3m), mingguan (6m), bulanan (1y)."""
    if range_key == "30d":
        return "daily", today - timedelta(days=29)
    if range_key == "3m":
        return "daily", today - timedelta(days=89)
    if range_key == "6m":
        return "weekly", today - timedelta(days=181)
    if range_key == "1y":
        return "monthly", _add_months(_month_start(today), -11)
    raise ValueError(f"range tidak dikenal: {range_key}")


def _bucket_start(d: date, granularity: str) -> date:
    if granularity == "daily":
        return d
    if granularity == "weekly":
        return d - timedelta(days=d.weekday())  # Senin
    return _month_start(d)


def _next_bucket(d: date, granularity: str) -> date:
    if granularity == "daily":
        return d + timedelta(days=1)
    if granularity == "weekly":
        return d + timedelta(days=7)
    return _add_months(d, 1)


def trends(ledger: Ledger, range_key: str, today: date) -> Trend:
    granularity, start = trend_range(range_key, today)
    sums: dict[date, list[int]] = {}
    for r in ledger.records:
        if start <= r.day <= today:
            b = _bucket_start(r.day, granularity)
            acc = sums.setdefault(b, [0, 0])
            acc[0] += r.sale
            acc[1] += r.expense
    points: list[TrendPoint] = []
    cursor = _bucket_start(start, granularity)
    while cursor <= today:
        omzet, peng = sums.get(cursor, [0, 0])
        margin = (ONE - Decimal(peng) / Decimal(omzet)) if omzet > 0 else None
        points.append(TrendPoint(date=cursor, omzet=omzet, pengeluaran=peng, margin=margin))
        cursor = _next_bucket(cursor, granularity)
    return Trend(granularity=granularity, start=start, end=today, series=tuple(points))
