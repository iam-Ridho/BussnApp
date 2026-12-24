"""Struktur data masukan Rule Engine dan agregasi jendela waktu (PRD 3.0, 3.5, 3.7).

Python murni dengan Decimal. Tidak ada akses database: lapisan data (app/services/rule_data.py)
mengubah baris database menjadi `DayRecord`, lalu seluruh rumus bekerja dari sini.
"""

from collections.abc import Mapping
from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import Decimal

from app.rule_engine.money import ZERO

# PRD 3.0. Kategori tetap (bukan konfigurasi): kelompok dan sifat biaya.
HPP_CATEGORIES = frozenset({"bahan_baku", "kemasan"})
FIXED_CATEGORIES = frozenset(
    {"tenaga_kerja", "sewa", "utilitas", "perawatan_alat", "administrasi_pajak"}
)
# Bobot sumber data untuk confidence (PRD 3.0)
SOURCE_WEIGHTS: Mapping[str, Decimal] = {
    "receipt": Decimal("1.0"),
    "bank_import": Decimal("1.0"),
    "quick_sale": Decimal("0.6"),
    "manual": Decimal("0.6"),
    "daily_recap": Decimal("0.4"),
}


@dataclass(frozen=True)
class DayRecord:
    """Ringkasan satu hari kalender. Satu baris ada jika hari itu punya minimal satu catatan
    (transaksi apa pun, termasuk yang bertag pribadi atau belum_ditag).

    Kolom uang (sale ... catalog_*) hanya menghitung transaksi bertag `usaha`.
    `expense_by_category` memakai kunci kategori; pengeluaran tanpa kategori dimasukkan
    ke 'lainnya' oleh lapisan data.
    """

    day: date
    tx_count: int = 0
    classified_count: int = 0
    sale: int = 0
    capital_in: int = 0
    expense: int = 0
    asset_purchase: int = 0
    debt_payment: int = 0
    expense_by_category: Mapping[str, int] = field(default_factory=dict)
    # Penjualan yang terhubung ke produk katalog (baris item dengan hpp_snapshot)
    catalog_sales: int = 0
    catalog_hpp: Decimal = ZERO  # sum(qty x hpp_snapshot)
    catalog_units: Decimal = ZERO  # sum(qty)
    catalog_margin: Decimal = ZERO  # sum(qty x (unit_price - hpp_snapshot))
    # Pengeluaran dari akun usaha (semua tag), dasar rasio "Campur" (PRD 3.7 indikator A)
    acct_expense: int = 0
    acct_expense_pribadi: int = 0


@dataclass(frozen=True)
class PeriodTotals:
    start: date
    end: date
    hari_data: int
    tx_count: int
    classified_count: int
    sale: int
    capital_in: int
    expense: int
    asset_purchase: int
    debt_payment: int
    expense_by_category: Mapping[str, int]
    catalog_sales: int
    catalog_hpp: Decimal
    catalog_units: Decimal
    catalog_margin: Decimal
    acct_expense: int
    acct_expense_pribadi: int

    @property
    def opex(self) -> int:
        return sum(v for k, v in self.expense_by_category.items() if k not in HPP_CATEGORIES)

    @property
    def purchases_hpp(self) -> int:
        return sum(v for k, v in self.expense_by_category.items() if k in HPP_CATEGORIES)

    @property
    def fixed_expense(self) -> int:
        return sum(v for k, v in self.expense_by_category.items() if k in FIXED_CATEGORIES)

    @property
    def variable_opex(self) -> int:
        """Biaya variabel di luar HPP."""
        return sum(
            v
            for k, v in self.expense_by_category.items()
            if k not in HPP_CATEGORIES and k not in FIXED_CATEGORIES
        )


@dataclass(frozen=True)
class Ledger:
    """Seluruh catatan usaha sampai tanggal acuan, terurut menurut hari."""

    records: tuple[DayRecord, ...]
    # Nilai transaksi usaha per sumber (source -> Rp), dasar V pada confidence
    source_values: Mapping[str, int] = field(default_factory=dict)

    @property
    def first_day(self) -> date | None:
        return min((r.day for r in self.records), default=None)

    def span_days(self, as_of: date) -> int:
        """Jumlah hari kalender dari catatan pertama sampai as_of, inklusif (0 jika belum ada)."""
        first = self.first_day
        if first is None or first > as_of:
            return 0
        return (as_of - first).days + 1

    def window_days(self, as_of: date, n: int) -> int:
        """Panjang jendela efektif: min(n, hari sejak catatan pertama + 1)."""
        return min(n, self.span_days(as_of))

    def hari_data(self, start: date | None, end: date) -> int:
        return sum(1 for r in self.records if (start is None or r.day >= start) and r.day <= end)

    def totals(self, start: date | None, end: date) -> PeriodTotals:
        rows = [r for r in self.records if (start is None or r.day >= start) and r.day <= end]
        by_cat: dict[str, int] = {}
        for r in rows:
            for k, v in r.expense_by_category.items():
                by_cat[k] = by_cat.get(k, 0) + v
        return PeriodTotals(
            start=start or (rows[0].day if rows else end),
            end=end,
            hari_data=len(rows),
            tx_count=sum(r.tx_count for r in rows),
            classified_count=sum(r.classified_count for r in rows),
            sale=sum(r.sale for r in rows),
            capital_in=sum(r.capital_in for r in rows),
            expense=sum(r.expense for r in rows),
            asset_purchase=sum(r.asset_purchase for r in rows),
            debt_payment=sum(r.debt_payment for r in rows),
            expense_by_category=by_cat,
            catalog_sales=sum(r.catalog_sales for r in rows),
            catalog_hpp=sum((r.catalog_hpp for r in rows), ZERO),
            catalog_units=sum((r.catalog_units for r in rows), ZERO),
            catalog_margin=sum((r.catalog_margin for r in rows), ZERO),
            acct_expense=sum(r.acct_expense for r in rows),
            acct_expense_pribadi=sum(r.acct_expense_pribadi for r in rows),
        )

    def streak(self, as_of: date) -> int:
        """Hari berurutan yang berakhir hari ini atau kemarin dengan minimal satu catatan."""
        days = {r.day for r in self.records if r.day <= as_of}
        cursor = as_of if as_of in days else as_of - timedelta(days=1)
        n = 0
        while cursor in days:
            n += 1
            cursor -= timedelta(days=1)
        return n
