from datetime import date
from decimal import Decimal

import pytest

from app.rule_engine.anomalies import evaluate_a02, median
from app.rule_engine.display import (
    months_display,
    percent_display,
    points_display,
    rupiah_display,
)
from app.rule_engine.growth import (
    Assumptions,
    average_monthly_growth,
    evaluate_gate,
    project,
)
from app.rule_engine.problems import (
    Problem,
    _sev_low,
    dampak_from_rp,
    rank_problems,
)
from app.rule_engine.scoring import BusinessProfile, diagnose
from app.rule_engine.windows import DayRecord, Ledger

D = Decimal


def test_format_tampilan_indonesia():
    assert rupiah_display(18_450_000) == "Rp18.450.000"
    assert rupiah_display(-2_500_000) == "-Rp2.500.000"
    assert percent_display(D("0.112")) == "11,2%"
    assert points_display(D("-0.084")) == "8,4 poin persentase"
    assert months_display(D("1.54")) == "1,5 bulan"
    assert months_display(None) == "tak terhingga"


@pytest.mark.parametrize(
    ("value", "expected"),
    [
        (D("-0.0399"), None),
        (D("-0.04"), "Sedang"),
        (D("-0.0799"), "Sedang"),
        (D("-0.08"), "Tinggi"),
        (D("0.01"), None),
    ],
)
def test_ambang_r01_tepat_di_batas(value, expected):
    assert _sev_low(value, D("-0.04"), D("-0.08")) == expected


@pytest.mark.parametrize(
    ("ratio", "expected"),
    [
        ("0.004999", 1),
        ("0.005", 2),
        ("0.0199", 2),
        ("0.02", 3),
        ("0.05", 4),
        ("0.10", 5),
        ("0.5", 5),
    ],
)
def test_skor_dampak_dari_rasio(ratio, expected):
    assert dampak_from_rp(D(ratio) * 1_000_000, D(1_000_000)) == expected


def test_skor_dampak_tanpa_omzet_adalah_terendah():
    assert dampak_from_rp(D(500), D(0)) == 1


def _p(rule, sev, dampak, kem):
    return Problem(rule, rule, sev, dampak, kem, dampak * kem, None, None, None, "", {})


def test_urutan_prioritas_deterministik():
    items = [
        _p("R09", "Sedang", 2, 3),
        _p("R06", "Tinggi", 4, 2),
        _p("R05", "Sedang", 4, 2),
        _p("R04", "Sedang", 3, 4),
        _p("R08", "Sedang", 3, 5),
    ]
    a = rank_problems(items)
    assert [p.rule_id for p in a] == ["R08", "R04", "R06", "R05", "R09"]
    assert [p.rank for p in a] == [1, 2, 3, 4, 5]
    assert [p.target_weeks for p in a] == [2, 2, 4, 4, 4]
    assert rank_problems(list(reversed(items))) == a  # urutan masukan tidak berpengaruh


def test_median_ganjil_dan_genap():
    assert median([3, 1, 2]) == D(2)
    assert median([10_000, 12_000]) == D(11_000)


def test_a02_ambang_dan_syarat():
    assert evaluate_a02(11_500, [10_000, 12_000, 9_000], "x").severity == "Sedang"  # 15% tepat
    assert evaluate_a02(11_499, [10_000, 10_000, 10_000], "x") is None
    assert evaluate_a02(13_000, [10_000, 10_000, 10_000], "x").severity == "Tinggi"
    assert evaluate_a02(99_999, [10_000], "x") is None  # butuh >= 2 pembelian sebelumnya
    assert evaluate_a02(99_999, [], "x") is None
    assert evaluate_a02(5, [0, 0], "x") is None  # median 0 tak terdefinisi


def _ledger(days: int, sale: int, expense: int, end: date = date(2026, 11, 30)) -> Ledger:
    from datetime import timedelta

    return Ledger(
        records=tuple(
            DayRecord(
                day=end - timedelta(days=i),
                sale=sale,
                expense=expense,
                expense_by_category={"bahan_baku": expense},
                tx_count=1,
                classified_count=1,
            )
            for i in range(days)
        )
    )


PROFILE = BusinessProfile(True, True, True, 10_000_000, 0, 0, 0)


def test_proyeksi_cmr_nol_tidak_dapat_dihitung():
    led = _ledger(60, 1_000_000, 1_000_000)  # HPP = omzet -> CMR 0
    diag = diagnose(led, PROFILE, date(2026, 11, 30))
    proj = project(
        "tambah_alat", 5_000_000, 8_000_000, diag, average_monthly_growth(led, date(2026, 11, 30))
    )
    assert proj.payback_min is None and "margin kontribusi" in (proj.payback_note or "")
    assert proj.kebutuhan_min > 0  # rentang modal tetap dihitung


def test_proyeksi_tren_turun_memberi_peringatan_dan_batas_bawah_u():
    from datetime import timedelta

    end = date(2026, 11, 30)
    records = []
    for i in range(90):
        d = end - timedelta(days=i)
        sale = 800_000 if i < 30 else 1_000_000  # W30 terbaru turun 20%
        records.append(
            DayRecord(
                day=d,
                sale=sale,
                expense=300_000,
                expense_by_category={"bahan_baku": 300_000},
                tx_count=1,
                classified_count=1,
            )
        )
    led = Ledger(records=tuple(records))
    diag = diagnose(led, PROFILE, end)
    g_m = average_monthly_growth(led, end)
    assert g_m is not None and g_m < 0
    proj = project("buka_cabang", 10_000_000, 12_000_000, diag, g_m)
    assert proj.u_rendah == D("0.02") and proj.u_tinggi == D("0.05")  # batas bawah clip
    assert proj.warnings and proj.payback_min is not None


def test_proyeksi_asumsi_pengguna_menggantikan_bawaan():
    led = _ledger(60, 1_000_000, 400_000)
    diag = diagnose(led, PROFILE, date(2026, 11, 30))
    base = project("tambah_stok", 1_000_000, 2_000_000, diag, D("0.1"))
    custom = project(
        "tambah_stok",
        1_000_000,
        2_000_000,
        diag,
        D("0.1"),
        Assumptions(
            mk_min_bulan=D(3),
            mk_maks_bulan=D(4),
            cadangan=D("0.2"),
            u_rendah=D("0.03"),
            u_tinggi=D("0.06"),
        ),
    )
    assert (
        custom.mk_min == 3 * diag.metrics.burn_bulanan
        and custom.mk_maks == 4 * diag.metrics.burn_bulanan
    )
    assert custom.kebutuhan_min > base.kebutuhan_min
    assert custom.u_rendah == D("0.03") and custom.u_tinggi == D("0.06")


def test_proyeksi_validasi_masukan():
    led = _ledger(30, 1_000_000, 400_000)
    diag = diagnose(led, PROFILE, date(2026, 11, 30))
    with pytest.raises(ValueError):
        project("tambah_alat", 5_000_000, 1_000_000, diag, None)
    with pytest.raises(ValueError):
        project("bukan_tujuan", 1, 2, diag, None)


def test_gerbang_terpenuhi_dan_alasan_gagal():
    assert evaluate_gate(80, "Tinggi", [("R04", "Sedang"), ("R05", "Sedang")]).met
    g = evaluate_gate(70, "Sedang", [("R05", "Tinggi"), ("R09", "Tinggi")])
    assert not g.met and len(g.reasons) == 3  # skor, keyakinan, R05 (R09 bukan penentu gerbang)
    assert evaluate_gate(75, "Tinggi", []).met  # skor tepat 75 memenuhi
    assert not evaluate_gate(74, "Tinggi", []).met
