"""Deteksi masalah R01-R11 dan prioritas (PRD 3.8, Modul E3).

Python murni dengan Decimal, tanpa akses database. Masukan: Ledger, profil, hasil `diagnose`,
dan data produk. Ambang dapat diganti lewat `params` (dibaca dari rule_config oleh lapisan data);
nilai bawaan di sini sama dengan seed migrasi 0005.

Keputusan MVP yang tidak dinyatakan eksplisit di PRD:
- Data minimum per aturan mengikuti indikator terkait: R02, R05, R06, R11 butuh hari_data >= 14;
  R07 butuh hari_data >= 30 dan setup lengkap; R08 butuh 7 hari sejak catatan pertama; R10 hanya
  bila indikator G dihitung; R01 sesuai PRD. R03 butuh pengeluaran akun usaha > 0.
  R04 dan R09 hanya dari profil, jadi dapat muncul di hari pertama.
- "Omzet bulanan" = omzet W30 dinormalkan ke 30 hari.
- R10: bila CMR tak dapat dihitung, dampak diberi nilai terendah (1) dan ditandai di facts.
- R11: produk berambang adalah produk aktif dengan Margin % < 20 dan omzet W30 > 0; aturan
  menyala bila total omzet produk itu >= 30% omzet W30. Severity Tinggi bila ada yang <= 0%.
"""

from collections.abc import Mapping
from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import Decimal
from typing import Any

from app.rule_engine.display import (
    months_display,
    number_display,
    percent_display,
    points_display,
    rupiah_display,
)
from app.rule_engine.money import ZERO, rupiah
from app.rule_engine.reports import profit_loss
from app.rule_engine.scoring import BusinessProfile, Diagnosis
from app.rule_engine.windows import Ledger

D = Decimal

RULE_TITLES: Mapping[str, str] = {
    "R01": "Margin turun",
    "R02": "Biaya bahan terkonsentrasi",
    "R03": "Uang pribadi tercampur",
    "R04": "Rekening usaha belum terpisah",
    "R05": "Runway pendek",
    "R06": "Di bawah break-even",
    "R07": "Kemampuan bayar rendah",
    "R08": "Disiplin pencatatan rendah",
    "R09": "NIB belum ada",
    "R10": "Omzet turun",
    "R11": "Produk margin rendah",
}
DEFAULT_KEMUDAHAN: Mapping[str, int] = {
    "R01": 3,
    "R02": 3,
    "R03": 4,
    "R04": 4,
    "R05": 2,
    "R06": 2,
    "R07": 2,
    "R08": 5,
    "R09": 3,
    "R10": 2,
    "R11": 4,
}
# Parameter bawaan; kunci sama dengan seed rule_config.
DEFAULT_PARAMS: Mapping[str, Mapping[str, Decimal]] = {
    "R01": {
        "sedang": D("-0.04"),
        "tinggi": D("-0.08"),
        "min_hari_data_paruh": D(10),
        "min_hari_penuh": D(90),
    },
    "R02": {"sedang": D("0.70"), "tinggi": D("0.80"), "potensi_hemat": D("0.05")},
    "R03": {"sedang": D("0.10"), "tinggi": D("0.25"), "dampak": D(3)},
    "R04": {"dampak": D(3)},
    "R05": {"sedang": D(2), "tinggi": D(1), "dampak_sedang": D(4), "dampak_tinggi": D(5)},
    "R06": {"sedang": D("1.0"), "tinggi": D("0.8"), "min_cmr": D("0.05")},
    "R07": {"sedang": D("1.25"), "tinggi": D("1.0"), "dampak": D(4)},
    "R08": {"sedang": D("0.50"), "tinggi": D("0.30"), "dampak": D(3)},
    "R09": {"dampak": D(2)},
    "R10": {"sedang": D("-0.10"), "tinggi": D("-0.20")},
    "R11": {"margin_rendah_pct": D(20), "porsi_omzet_min": D("0.30")},
}
MIN_DAYS_W30_RULES = 14
GATE_RULES = ("R05", "R06", "R07")
TARGET_WEEKS = {1: 2, 2: 2, 3: 4, 4: 4, 5: 4}


@dataclass(frozen=True)
class ProductWindow:
    """Produk aktif dengan omzet W30 dan Margin % dari katalog (PRD 3.4)."""

    name: str
    omzet_w30: int
    margin_pct: Decimal  # persen, mis. 18.50


@dataclass(frozen=True)
class Problem:
    rule_id: str
    title: str
    severity: str  # 'Sedang' | 'Tinggi'
    dampak: int  # 1..5
    kemudahan: int  # 1..5
    priority: int  # dampak x kemudahan
    rank: int | None  # 1..n; None sebelum diurutkan
    trigger_value: Decimal | None
    dampak_rp: int | None
    summary: str
    facts: dict[str, Any] = field(default_factory=dict)

    @property
    def target_weeks(self) -> int | None:
        return TARGET_WEEKS.get(self.rank) if self.rank is not None else None


def dampak_from_rp(dampak_rp: Decimal, omzet_bulanan: Decimal) -> int:
    """Rasio dampak Rp terhadap omzet bulanan -> skor 1..5 (PRD 3.8)."""
    if omzet_bulanan <= 0:
        return 1
    ratio = dampak_rp / omzet_bulanan
    if ratio >= D("0.10"):
        return 5
    if ratio >= D("0.05"):
        return 4
    if ratio >= D("0.02"):
        return 3
    if ratio >= D("0.005"):
        return 2
    return 1


def _p(params: Mapping[str, Mapping[str, Decimal]], rule: str) -> Mapping[str, Decimal]:
    return {**DEFAULT_PARAMS[rule], **params.get(rule, {})}


def _mk(
    rule: str,
    severity: str,
    dampak: int,
    kemudahan: Mapping[str, int],
    trigger: Decimal | None,
    summary: str,
    dampak_rp: int | None = None,
    **facts: Any,
) -> Problem:
    k = kemudahan[rule]
    return Problem(
        rule_id=rule,
        title=RULE_TITLES[rule],
        severity=severity,
        dampak=dampak,
        kemudahan=k,
        priority=dampak * k,
        rank=None,
        trigger_value=trigger,
        dampak_rp=dampak_rp,
        summary=summary,
        facts=facts,
    )


def _sev_low(value: Decimal, sedang: Decimal, tinggi: Decimal) -> str | None:
    """Pemicu bila nilai <= ambang (makin kecil makin buruk)."""
    if value <= tinggi:
        return "Tinggi"
    if value <= sedang:
        return "Sedang"
    return None


def _nm_window(ledger: Ledger, start: date, end: date) -> tuple[Decimal | None, int]:
    t = ledger.totals(start, end)
    return profit_loss(t).nm, t.hari_data


def _r01(
    ledger: Ledger, as_of: date, p: Mapping[str, Decimal], omzet_bulanan: Decimal
) -> tuple[str, Decimal, Decimal, Decimal, Decimal, str] | None:
    span = ledger.span_days(as_of)
    min_paruh = int(p["min_hari_data_paruh"])
    if span >= int(p["min_hari_penuh"]):
        new = (as_of - timedelta(days=29), as_of)
        old = (as_of - timedelta(days=89), as_of - timedelta(days=60))
        label = "30 hari terakhir dibanding 30 hari pada 61 sampai 90 hari lalu"
    elif span >= 21:
        mid = span // 2
        first = ledger.first_day
        assert first is not None
        old = (first, first + timedelta(days=mid - 1))
        new = (as_of - timedelta(days=mid - 1), as_of)
        label = "paruh terbaru dibanding paruh pertama data"
    else:
        return None
    nm_new, days_new = _nm_window(ledger, *new)
    nm_old, days_old = _nm_window(ledger, *old)
    if nm_new is None or nm_old is None or days_new < min_paruh or days_old < min_paruh:
        return None
    delta = nm_new - nm_old
    sev = _sev_low(delta, p["sedang"], p["tinggi"])
    if sev is None:
        return None
    dampak_rp = abs(delta) * omzet_bulanan
    return sev, delta, nm_old, nm_new, dampak_rp, label


def evaluate_problems(
    ledger: Ledger,
    profile: BusinessProfile,
    diag: Diagnosis,
    as_of: date,
    products: tuple[ProductWindow, ...] = (),
    params: Mapping[str, Mapping[str, Decimal]] | None = None,
    kemudahan: Mapping[str, int] | None = None,
    enabled: Mapping[str, bool] | None = None,
) -> list[Problem]:
    """Jalankan R01-R11, urutkan menurut prioritas, dan beri peringkat serta target minggu."""
    prm = params or {}
    kem = {**DEFAULT_KEMUDAHAN, **(kemudahan or {})}
    on = enabled or {}
    out: list[Problem] = []
    m = diag.metrics
    hari = diag.hari_data

    def active(rule: str) -> bool:
        return on.get(rule, True)

    omzet_bulanan = ZERO
    t30 = None
    if m is not None and m.hari_w30 > 0:
        t30 = ledger.totals(as_of - timedelta(days=m.hari_w30 - 1), as_of)
        omzet_bulanan = D(t30.sale) * D(30) / D(m.hari_w30)

    # R01
    if active("R01") and m is not None:
        p = _p(prm, "R01")
        r = _r01(ledger, as_of, p, omzet_bulanan)
        if r is not None:
            sev, delta, nm_old, nm_new, dampak_rp, label = r
            out.append(
                _mk(
                    "R01",
                    sev,
                    dampak_from_rp(dampak_rp, omzet_bulanan),
                    kem,
                    delta,
                    f"Margin bersih turun {points_display(delta)}, dari {percent_display(nm_old)} "
                    f"menjadi {percent_display(nm_new)} ({label}).",
                    rupiah(dampak_rp),
                    nm_awal=nm_old,
                    nm_akhir=nm_new,
                    selisih=delta,
                    pemicu=f"turun {points_display(-delta)}",
                )
            )

    # R02
    if active("R02") and m is not None and t30 is not None and hari >= MIN_DAYS_W30_RULES:
        p = _p(prm, "R02")
        if t30.expense > 0:
            bahan = t30.expense_by_category.get("bahan_baku", 0)
            share = D(bahan) / D(t30.expense)
            sev = "Tinggi" if share >= p["tinggi"] else "Sedang" if share >= p["sedang"] else None
            if sev:
                bahan_bln = D(bahan) * D(30) / D(m.hari_w30)
                dampak_rp = p["potensi_hemat"] * bahan_bln
                out.append(
                    _mk(
                        "R02",
                        sev,
                        dampak_from_rp(dampak_rp, omzet_bulanan),
                        kem,
                        share,
                        f"Bahan baku menghabiskan {percent_display(share)} dari seluruh "
                        "pengeluaran 30 hari terakhir.",
                        rupiah(dampak_rp),
                        porsi_bahan=share,
                        pemicu=percent_display(share),
                    )
                )

    # R03 dan R04 (R04 dari profil)
    if active("R03") and m is not None and m.campur > 0 and diag.metrics is not None:
        p = _p(prm, "R03")
        if m.campur > p["sedang"]:
            sev = "Tinggi" if m.campur > p["tinggi"] else "Sedang"
            out.append(
                _mk(
                    "R03",
                    sev,
                    int(p["dampak"]),
                    kem,
                    m.campur,
                    f"{percent_display(m.campur)} pengeluaran akun usaha adalah uang pribadi.",
                    campur=m.campur,
                    pemicu=percent_display(m.campur),
                )
            )
    if active("R04") and not profile.rekening_terpisah:
        p = _p(prm, "R04")
        out.append(
            _mk(
                "R04",
                "Sedang",
                int(p["dampak"]),
                kem,
                None,
                "Rekening usaha belum dipisah dari rekening pribadi.",
                pemicu="belum terpisah",
            )
        )

    # R05
    if active("R05") and m is not None and hari >= MIN_DAYS_W30_RULES and m.runway is not None:
        p = _p(prm, "R05")
        if m.runway < p["sedang"]:
            tinggi = m.runway < p["tinggi"]
            out.append(
                _mk(
                    "R05",
                    "Tinggi" if tinggi else "Sedang",
                    int(p["dampak_tinggi"] if tinggi else p["dampak_sedang"]),
                    kem,
                    m.runway,
                    f"Kas hanya cukup untuk {months_display(m.runway)} pengeluaran.",
                    runway=m.runway,
                    saldo_kas=m.saldo_kas,
                    burn_bulanan=m.burn_bulanan,
                    pemicu=months_display(m.runway),
                )
            )

    # R06
    be = diag.breakeven
    if (
        active("R06")
        and m is not None
        and be is not None
        and hari >= MIN_DAYS_W30_RULES
        and be.dapat_dihitung
        and be.rasio_aman is not None
        and be.cmr is not None
        and be.bep_harian is not None
    ):
        p = _p(prm, "R06")
        if be.rasio_aman < p["sedang"] and be.cmr >= p["min_cmr"]:
            sev = "Tinggi" if be.rasio_aman < p["tinggi"] else "Sedang"
            assert t30 is not None
            bep_dec = (D(be.biaya_tetap_bulanan) / D(30)) / be.cmr
            avg_daily = D(t30.sale) / D(m.hari_w30)
            dampak_rp = (bep_dec - avg_daily) * D(30) * be.cmr
            out.append(
                _mk(
                    "R06",
                    sev,
                    dampak_from_rp(dampak_rp, omzet_bulanan),
                    kem,
                    be.rasio_aman,
                    f"Omzet harian rata-rata {rupiah_display(be.omzet_rata_harian)} masih di "
                    f"bawah titik impas harian {rupiah_display(be.bep_harian)}.",
                    rupiah(dampak_rp),
                    rasio_aman=be.rasio_aman,
                    bep_harian=be.bep_harian,
                    omzet_rata_harian=be.omzet_rata_harian,
                    pemicu=number_display(be.rasio_aman, 2),
                )
            )

    # R07
    if (
        active("R07")
        and m is not None
        and hari >= 30
        and profile.setup_lengkap
        and m.dscr is not None
    ):
        p = _p(prm, "R07")
        if m.dscr < p["sedang"]:
            out.append(
                _mk(
                    "R07",
                    "Tinggi" if m.dscr < p["tinggi"] else "Sedang",
                    int(p["dampak"]),
                    kem,
                    m.dscr,
                    f"Surplus bulanan hanya {number_display(m.dscr, 2)} kali cicilan "
                    f"({rupiah_display(profile.cicilan_bulanan)} per bulan).",
                    dscr=m.dscr,
                    cicilan_bulanan=profile.cicilan_bulanan,
                    pemicu=number_display(m.dscr, 2),
                )
            )

    # R08
    if active("R08") and m is not None and m.span_days >= 7:
        p = _p(prm, "R08")
        if m.r30 < p["sedang"]:
            out.append(
                _mk(
                    "R08",
                    "Tinggi" if m.r30 < p["tinggi"] else "Sedang",
                    int(p["dampak"]),
                    kem,
                    m.r30,
                    f"Pencatatan hanya terisi pada {percent_display(m.r30, 0)} hari "
                    "dalam 30 hari terakhir.",
                    r30=m.r30,
                    pemicu=percent_display(m.r30, 0),
                )
            )

    # R09
    if active("R09") and not profile.nib_punya and not profile.nib_proses:
        p = _p(prm, "R09")
        out.append(
            _mk(
                "R09",
                "Sedang",
                int(p["dampak"]),
                kem,
                None,
                "NIB usaha belum ada.",
                pemicu="belum ada",
            )
        )

    # R10
    if active("R10") and m is not None and m.g is not None:
        g_ind = next((i for i in diag.indicators if i.code == "G"), None)
        if g_ind is not None and g_ind.available:
            p = _p(prm, "R10")
            sev = _sev_low(m.g, p["sedang"], p["tinggi"])
            if sev:
                selisih = abs(D(m.omzet_w30) - D(m.omzet_w30_prev))
                cmr = be.cmr if be is not None else None
                if cmr is not None and cmr > 0:
                    dampak_rp: Decimal | None = selisih * cmr
                    dampak = dampak_from_rp(dampak_rp, omzet_bulanan)
                else:
                    dampak_rp, dampak = None, 1
                out.append(
                    _mk(
                        "R10",
                        sev,
                        dampak,
                        kem,
                        m.g,
                        f"Omzet 30 hari terakhir turun {percent_display(abs(m.g))} dari 30 hari "
                        "sebelumnya.",
                        rupiah(dampak_rp) if dampak_rp is not None else None,
                        g=m.g,
                        omzet_terbaru=m.omzet_w30,
                        omzet_sebelumnya=m.omzet_w30_prev,
                        dampak_dihitung=dampak_rp is not None,
                        pemicu=percent_display(m.g),
                    )
                )

    # R11
    if active("R11") and m is not None and t30 is not None and hari >= MIN_DAYS_W30_RULES:
        p = _p(prm, "R11")
        batas = p["margin_rendah_pct"]
        low = [x for x in products if x.omzet_w30 > 0 and x.margin_pct < batas]
        total = t30.sale
        low_omzet = sum(x.omzet_w30 for x in low)
        if low and total > 0 and D(low_omzet) / D(total) >= p["porsi_omzet_min"]:
            dampak_rp = sum(
                (
                    D(x.omzet_w30) * D(30) / D(m.hari_w30) * ((batas - x.margin_pct) / D(100))
                    for x in low
                ),
                ZERO,
            )
            sev = "Tinggi" if any(x.margin_pct <= 0 for x in low) else "Sedang"
            names = ", ".join(x.name for x in sorted(low, key=lambda x: x.name))
            out.append(
                _mk(
                    "R11",
                    sev,
                    dampak_from_rp(dampak_rp, omzet_bulanan),
                    kem,
                    D(low_omzet) / D(total),
                    f"Produk bermargin di bawah {number_display(batas, 0)}% ({names}) menyumbang "
                    f"{percent_display(D(low_omzet) / D(total), 0)} omzet.",
                    rupiah(dampak_rp),
                    porsi_omzet=D(low_omzet) / D(total),
                    produk=names,
                    pemicu=percent_display(D(low_omzet) / D(total), 0),
                )
            )

    return rank_problems(out)


def rank_problems(problems: list[Problem]) -> list[Problem]:
    """Prioritas menurun, severity Tinggi lebih dulu, Dampak menurun, ID menaik (PRD 3.8)."""
    ordered = sorted(
        problems,
        key=lambda x: (-x.priority, 0 if x.severity == "Tinggi" else 1, -x.dampak, x.rule_id),
    )
    return [Problem(**{**p.__dict__, "rank": i}) for i, p in enumerate(ordered, start=1)]
