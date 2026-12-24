from datetime import date, timedelta
from decimal import Decimal

import pytest

from app.rule_engine import reports
from app.rule_engine.money import round_places
from app.rule_engine.windows import DayRecord, Ledger


def _ledger(days: list[tuple[str, int, int]]) -> Ledger:
    return Ledger(
        records=tuple(
            DayRecord(day=date.fromisoformat(d), sale=s, expense=e, tx_count=1, classified_count=1)
            for d, s, e in days
        )
    )


def test_streak_berakhir_hari_ini_atau_kemarin():
    led = _ledger([("2026-11-28", 1, 0), ("2026-11-29", 1, 0), ("2026-11-30", 1, 0)])
    assert led.streak(date(2026, 11, 30)) == 3
    assert led.streak(date(2026, 12, 1)) == 3  # belum ada catatan hari ini, kemarin ada
    assert led.streak(date(2026, 12, 2)) == 0


def test_window_days_dibatasi_hari_sejak_catatan_pertama():
    led = _ledger([("2026-11-26", 1, 0)])
    assert led.window_days(date(2026, 11, 30), 30) == 5
    assert led.window_days(date(2026, 11, 30), 3) == 3
    assert Ledger(records=()).window_days(date(2026, 11, 30), 30) == 0


def test_cash_flow_dan_runway_tanpa_catatan():
    cf = reports.cash_flow(Ledger(records=()), date(2026, 11, 1), date(2026, 11, 30), 1_000)
    assert cf.saldo_akhir == 1_000 and cf.runway_bulan is None and cf.burn_bulanan == 0


def test_laba_rugi_omzet_nol_tidak_membagi_nol():
    pl = reports.profit_loss(Ledger(records=()).totals(date(2026, 11, 1), date(2026, 11, 30)))
    assert pl.gm is None and pl.nm is None and pl.omzet == 0


def test_neraca_utang_tidak_negatif():
    cum = Ledger(
        records=(DayRecord(day=date(2026, 11, 1), debt_payment=900, tx_count=1),)
    ).totals(None, date(2026, 11, 1))
    bs = reports.balance_sheet(1_000, 0, 500, 0, cum)
    assert bs.utang == 0 and bs.kas == 100 and bs.modal == 100


def test_tren_harian_mengisi_hari_kosong():
    led = _ledger([("2026-11-30", 1_000, 600)])
    tr = reports.trends(led, "30d", date(2026, 11, 30))
    assert tr.granularity == "daily" and len(tr.series) == 30
    last = tr.series[-1]
    assert (last.omzet, last.pengeluaran) == (1_000, 600)
    assert round_places(last.margin, 2) == Decimal("0.40")
    assert tr.series[0].margin is None  # omzet 0


def test_tren_mingguan_dan_bulanan():
    led = _ledger([("2026-11-30", 100, 0), ("2026-11-02", 50, 0)])
    weekly = reports.trends(led, "6m", date(2026, 11, 30))
    assert weekly.granularity == "weekly"
    assert all(p.date.weekday() == 0 for p in weekly.series)
    assert sum(p.omzet for p in weekly.series) == 150
    monthly = reports.trends(led, "1y", date(2026, 11, 30))
    assert monthly.granularity == "monthly" and len(monthly.series) == 12
    assert monthly.series[-1].date == date(2026, 11, 1) and monthly.series[-1].omzet == 150
    assert monthly.series[0].date == date(2025, 12, 1)


def test_tren_range_tidak_dikenal():
    with pytest.raises(ValueError):
        reports.trend_range("2y", date(2026, 11, 30))


def test_tanggal_masa_depan_diabaikan():
    led = _ledger([("2026-11-30", 100, 0), ("2026-12-05", 999, 0)])
    assert led.totals(None, date(2026, 11, 30)).sale == 100
    assert led.span_days(date(2026, 11, 30) + timedelta(days=0)) == 1
