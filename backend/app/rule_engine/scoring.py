"""Skor Kesiapan, 7 indikator, Confidence, Runway, dan Break-even (PRD 3.6 dan 3.7, Modul E1/E2).

Python murni dengan Decimal, tanpa float dan tanpa akses database. Masukan sama menghasilkan
keluaran sama persis (E1-02).

Keputusan MVP yang tidak dinyatakan eksplisit di PRD:
- "hari sejak catatan pertama" dihitung inklusif (span = selisih hari + 1), konsisten dengan
  definisi R30 dan W di PRD. Ambang G (>= 60) dan D (>= 7) memakai span itu.
- Jendela normalisasi hari_W memakai hari kalender efektif min(n, span), bukan hari_data.
- Syarat "hari_data" untuk P, C, E, B memakai hari_data seluruh riwayat sampai tanggal acuan.
- G tidak dihitung jika omzet jendela W30 sebelumnya = 0 (pertumbuhan tak terdefinisi).
- C: bila omzet W90 = 0, komponen NCF bernilai 0 (terburuk).
- RasioKlasifikasi: kategori hanya disyaratkan untuk pengeluaran (penjualan, modal, aset, dan
  cicilan tidak punya kategori).
- V (confidence) dihitung dari seluruh transaksi usaha, bukan hanya W90.
- Anomali Tinggi (A_tinggi) diterima sebagai masukan; sumbernya (tabel anomalies) baru ada
  di Tahap 4, sehingga Tahap 3 memasukkan 0.
- BEP: biaya tetap, CMR, dan HPP memakai W90; omzet rata-rata harian memakai W30.
"""

from collections.abc import Mapping
from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import ROUND_CEILING, Decimal
from typing import Any

from app.rule_engine.diagnosis_awal import (
    DiagnosisAwalInput,
    debt_to_asset_ratio,
    diagnosis_awal,
)
from app.rule_engine.money import HUNDRED, ONE, ZERO, clip, lin, round_score, rupiah
from app.rule_engine.reports import (
    balance_sheet,
    burn_and_runway,
    cash_balance,
    compute_hpp,
    profit_loss,
)
from app.rule_engine.windows import SOURCE_WEIGHTS, Ledger, PeriodTotals

INDICATOR_ORDER = ("P", "C", "G", "E", "D", "B", "A")
INDICATOR_NAMES = {
    "P": "Profitabilitas",
    "C": "Arus Kas",
    "G": "Pertumbuhan",
    "E": "Efisiensi Biaya",
    "D": "Disiplin Pencatatan",
    "B": "Kemampuan Bayar",
    "A": "Administrasi",
}
DEFAULT_WEIGHTS: Mapping[str, Decimal] = {
    "P": Decimal("0.20"),
    "C": Decimal("0.20"),
    "G": Decimal("0.10"),
    "E": Decimal("0.15"),
    "D": Decimal("0.15"),
    "B": Decimal("0.10"),
    "A": Decimal("0.10"),
}

# Data minimum (PRD 3.6)
MIN_DAYS_PCE = 14
MIN_SPAN_G = 60
MIN_DAYS_PER_WINDOW_G = 10
MIN_SPAN_D = 7
MIN_DAYS_B = 30
PROVISIONAL_BELOW = 4

D = Decimal


@dataclass(frozen=True)
class ScoringConfig:
    """Bobot dan saklar indikator; dibaca dari tabel scoring_config (PRD 3.6)."""

    weights: Mapping[str, Decimal] = field(default_factory=lambda: dict(DEFAULT_WEIGHTS))
    enabled: Mapping[str, bool] = field(
        default_factory=lambda: dict.fromkeys(INDICATOR_ORDER, True)
    )


@dataclass(frozen=True)
class BusinessProfile:
    nib_punya: bool
    rekening_terpisah: bool
    setup_lengkap: bool
    opening_cash: int  # saldo kas awal akun usaha
    setup_assets: int  # aset tetap dari setup
    setup_debt_remaining: int  # sisa utang aktif dari setup
    cicilan_bulanan: int  # cicilan bulanan utang aktif dari setup
    stock_value: int = 0  # nilai stok pada tanggal acuan
    nib_proses: bool = False  # status NIB 'proses' (bukan 'belum'); dipakai aturan R09


@dataclass(frozen=True)
class IndicatorResult:
    code: str
    name: str
    weight: Decimal
    available: bool
    score: Decimal | None
    missing_requirement: str | None
    inputs: dict[str, Any]


@dataclass(frozen=True)
class Confidence:
    k: Decimal  # 0..1, 3 desimal
    level: str  # Rendah | Sedang | Tinggi
    label: str  # "Rendah: baru 12 hari data"
    reason: str
    capped: bool
    components: dict[str, Decimal]


@dataclass(frozen=True)
class Breakeven:
    dapat_dihitung: bool
    keterangan: str | None
    biaya_tetap_bulanan: int
    cmr: Decimal | None
    bep_harian: int | None
    bep_unit: int | None
    omzet_rata_harian: int
    rasio_aman: Decimal | None  # None = tak terhingga atau tak dapat dihitung
    peringatan: bool  # RasioAman < 1


@dataclass(frozen=True)
class Metrics:
    """Angka antara yang juga dipakai aturan masalah (Tahap 4)."""

    hari_data: int
    span_days: int
    hari_w30: int
    hari_w90: int
    omzet_w90: int
    nm: Decimal | None
    gm: Decimal | None
    opex_ratio: Decimal | None
    hpp_ratio: Decimal | None
    ncf: Decimal | None
    saldo_kas: int
    burn_bulanan: int
    runway: Decimal | None  # None = tak terhingga
    omzet_w30: int
    omzet_w30_prev: int
    g: Decimal | None
    r30: Decimal
    streak: int
    rasio_klasifikasi: Decimal
    dscr: Decimal | None
    dar: Decimal
    aset: int
    utang: int
    campur: Decimal


@dataclass(frozen=True)
class Diagnosis:
    as_of: date
    score: int
    category: str
    color: str
    is_provisional: bool
    n_ind: int
    hari_data: int
    confidence: Confidence
    indicators: tuple[IndicatorResult, ...]
    breakeven: Breakeven | None
    metrics: Metrics | None
    diagnosis_awal: bool


def score_category(score: int) -> tuple[str, str]:
    if score < 40:
        return "Belum Siap", "merah"
    if score < 60:
        return "Perlu Perbaikan", "oranye"
    if score < 80:
        return "Cukup Siap", "kuning"
    return "Siap Berkembang", "hijau"


# --------------------------------------------------------------------------- confidence


def compute_confidence(
    hari_data: int,
    hari_w30: int,
    window30_days: int,
    source_values: Mapping[str, int],
    n_ind: int,
) -> Confidence:
    """K = 0,40 min(1, hari/60) + 0,25 R30 + 0,20 V + 0,15 n_ind/7 (PRD 3.6)."""
    r30 = D(hari_w30) / D(window30_days) if window30_days > 0 else ZERO
    total_value = sum(source_values.values())
    v = (
        sum((D(val) * SOURCE_WEIGHTS.get(src, ZERO) for src, val in source_values.items()), ZERO)
        / D(total_value)
        if total_value > 0
        else ZERO
    )
    c_hari = min(ONE, D(hari_data) / D(60))
    c_n = D(n_ind) / D(7)
    k = D("0.40") * c_hari + D("0.25") * r30 + D("0.20") * v + D("0.15") * c_n
    k = k.quantize(D("0.001"))

    if k < D("0.40"):
        level = "Rendah"
    elif k < D("0.70"):
        level = "Sedang"
    else:
        level = "Tinggi"
    capped = False
    if hari_data < 14 and level != "Rendah":
        level, capped = "Rendah", True
    elif hari_data < 30 and level == "Tinggi":
        level, capped = "Sedang", True

    components = {"hari": c_hari, "r30": r30, "v": v, "n_ind": c_n}
    if hari_data == 0:
        reason = "belum ada data transaksi"
    else:
        lowest = min(components, key=lambda name: (components[name], list(components).index(name)))
        if capped:
            lowest = "hari"
        reason = {
            "hari": f"{hari_data} hari data" if hari_data >= 60 else f"baru {hari_data} hari data",
            "r30": f"pencatatan 30 hari terakhir baru {hari_w30} dari {window30_days} hari",
            "v": "sebagian besar data berupa catatan manual atau rekap",
            "n_ind": f"baru {n_ind} dari 7 indikator yang bisa dihitung",
        }[lowest]
    return Confidence(
        k=k,
        level=level,
        label=f"{level}: {reason}",
        reason=reason,
        capped=capped,
        components=components,
    )


# --------------------------------------------------------------------------- indikator


def _ratio(num: int, den: int) -> Decimal | None:
    return D(num) / D(den) if den > 0 else None


def _unavailable(code: str, weight: Decimal, why: str, **inputs: Any) -> IndicatorResult:
    return IndicatorResult(code, INDICATOR_NAMES[code], weight, False, None, why, dict(inputs))


def _available(code: str, weight: Decimal, score: Decimal, **inputs: Any) -> IndicatorResult:
    return IndicatorResult(code, INDICATOR_NAMES[code], weight, True, score, None, dict(inputs))


def _days_need(need: int, have: int) -> str:
    return f"butuh {need} hari data (baru {have})"


def compute_breakeven(
    t90: PeriodTotals, t30: PeriodTotals, hari_w90: int, hari_w30: int, cicilan: int
) -> Breakeven:
    omzet = t90.sale
    biaya_tetap = D(t90.fixed_expense) * D(30) / D(hari_w90) + D(cicilan)
    omzet_rata = D(t30.sale) / D(hari_w30)
    base = {
        "biaya_tetap_bulanan": rupiah(biaya_tetap),
        "omzet_rata_harian": rupiah(omzet_rata),
    }
    if omzet <= 0:
        return Breakeven(
            False,
            "tidak dapat dihitung: belum ada penjualan",
            cmr=None,
            bep_harian=None,
            bep_unit=None,
            rasio_aman=None,
            peringatan=False,
            **base,
        )
    hpp = compute_hpp(t90).hpp
    cmr = D(omzet - hpp - t90.variable_opex) / D(omzet)
    if cmr < D("0.05"):
        return Breakeven(
            False,
            "tidak dapat dihitung: margin kontribusi terlalu tipis",
            cmr=cmr,
            bep_harian=None,
            bep_unit=None,
            rasio_aman=None,
            peringatan=False,
            **base,
        )
    bep_harian_dec = (biaya_tetap / D(30)) / cmr
    bep_unit = None
    if t30.catalog_units > 0:
        avg_margin = t30.catalog_margin / t30.catalog_units
        if avg_margin > 0:
            bep_unit = int(((biaya_tetap / D(30)) / avg_margin).to_integral_value(ROUND_CEILING))
    if bep_harian_dec == 0:
        rasio, warn, note = None, False, "tidak ada biaya tetap tercatat"
    else:
        rasio = omzet_rata / bep_harian_dec
        warn, note = rasio < ONE, None
    return Breakeven(
        True,
        note,
        cmr=cmr,
        bep_harian=rupiah(bep_harian_dec),
        bep_unit=bep_unit,
        rasio_aman=rasio,
        peringatan=warn,
        **base,
    )


def diagnose(
    ledger: Ledger,
    profile: BusinessProfile,
    as_of: date,
    config: ScoringConfig | None = None,
    a_tinggi: int = 0,
) -> Diagnosis:
    cfg = config or ScoringConfig()
    hari_data = ledger.hari_data(None, as_of)
    if hari_data == 0:
        return _diagnosis_awal(profile, as_of, cfg)

    span = ledger.span_days(as_of)
    hari_w30 = ledger.window_days(as_of, 30)
    hari_w90 = ledger.window_days(as_of, 90)
    t30 = ledger.totals(as_of - timedelta(days=hari_w30 - 1), as_of)
    t90 = ledger.totals(as_of - timedelta(days=hari_w90 - 1), as_of)
    cumulative = ledger.totals(None, as_of)

    pl = profit_loss(t90)
    hpp90 = compute_hpp(t90).hpp
    omzet = t90.sale
    opex_ratio = _ratio(pl.opex_total, omzet)
    hpp_ratio = _ratio(hpp90, omzet)
    ncf = D(t90.sale - t90.expense - t90.debt_payment) / D(omzet) if omzet > 0 else None

    saldo = cash_balance(profile.opening_cash, cumulative)
    burn, runway = burn_and_runway(ledger, as_of, saldo)

    # Pertumbuhan: dua jendela 30 hari penuh yang berurutan
    new_start, prev_start, prev_end = (
        as_of - timedelta(days=29),
        as_of - timedelta(days=59),
        as_of - timedelta(days=30),
    )
    t_new = ledger.totals(new_start, as_of)
    t_prev = ledger.totals(prev_start, prev_end)
    g = (D(t_new.sale) - D(t_prev.sale)) / D(t_prev.sale) if t_prev.sale > 0 else None

    r30 = D(t30.hari_data) / D(hari_w30)
    streak = ledger.streak(as_of)
    rasio_klas = D(t30.classified_count) / D(t30.tx_count) if t30.tx_count > 0 else ZERO

    bs = balance_sheet(
        profile.opening_cash,
        profile.setup_assets,
        profile.setup_debt_remaining,
        profile.stock_value,
        cumulative,
    )
    dar = debt_to_asset_ratio(bs.utang, bs.aset)
    cicilan = profile.cicilan_bulanan
    dscr = None
    if cicilan > 0:
        monthly_surplus = D(t90.sale - t90.expense) * D(30) / D(hari_w90)
        dscr = monthly_surplus / D(cicilan)
    campur = D(t90.acct_expense_pribadi) / D(t90.acct_expense) if t90.acct_expense > 0 else ZERO

    metrics = Metrics(
        hari_data=hari_data,
        span_days=span,
        hari_w30=hari_w30,
        hari_w90=hari_w90,
        omzet_w90=omzet,
        nm=pl.nm,
        gm=pl.gm,
        opex_ratio=opex_ratio,
        hpp_ratio=hpp_ratio,
        ncf=ncf,
        saldo_kas=saldo,
        burn_bulanan=rupiah(burn),
        runway=runway,
        omzet_w30=t_new.sale,
        omzet_w30_prev=t_prev.sale,
        g=g,
        r30=r30,
        streak=streak,
        rasio_klasifikasi=rasio_klas,
        dscr=dscr,
        dar=dar,
        aset=bs.aset,
        utang=bs.utang,
        campur=campur,
    )

    w = cfg.weights
    inds: dict[str, IndicatorResult] = {}

    def off(code: str) -> bool:
        return not cfg.enabled.get(code, True)

    # P
    if off("P"):
        inds["P"] = _unavailable("P", w["P"], "dinonaktifkan di konfigurasi")
    elif hari_data < MIN_DAYS_PCE:
        inds["P"] = _unavailable("P", w["P"], _days_need(MIN_DAYS_PCE, hari_data))
    elif omzet <= 0:
        inds["P"] = _unavailable("P", w["P"], "butuh omzet lebih dari 0")
    else:
        assert pl.nm is not None and pl.gm is not None
        s = D("0.6") * lin(pl.nm, ZERO, D("0.20")) + D("0.4") * lin(pl.gm, D("0.20"), D("0.60"))
        inds["P"] = _available("P", w["P"], s, nm=pl.nm, gm=pl.gm, omzet=omzet)

    # C
    if off("C"):
        inds["C"] = _unavailable("C", w["C"], "dinonaktifkan di konfigurasi")
    elif hari_data < MIN_DAYS_PCE:
        inds["C"] = _unavailable("C", w["C"], _days_need(MIN_DAYS_PCE, hari_data))
    else:
        ncf_score = lin(ncf, D("-0.10"), D("0.15")) if ncf is not None else ZERO
        runway_eff = D(6) if runway is None else runway
        s = D("0.5") * ncf_score + D("0.5") * lin(runway_eff, ONE, D(6))
        inds["C"] = _available(
            "C", w["C"], s, ncf=ncf, runway=runway, saldo_kas=saldo, burn_bulanan=rupiah(burn)
        )

    # G
    if off("G"):
        inds["G"] = _unavailable("G", w["G"], "dinonaktifkan di konfigurasi")
    elif span < MIN_SPAN_G:
        inds["G"] = _unavailable("G", w["G"], f"butuh {MIN_SPAN_G} hari sejak catatan pertama")
    elif t_new.hari_data < MIN_DAYS_PER_WINDOW_G or t_prev.hari_data < MIN_DAYS_PER_WINDOW_G:
        inds["G"] = _unavailable(
            "G", w["G"], f"tiap jendela 30 hari butuh minimal {MIN_DAYS_PER_WINDOW_G} hari data"
        )
    elif g is None:
        inds["G"] = _unavailable("G", w["G"], "butuh omzet lebih dari 0 pada 30 hari sebelumnya")
    else:
        inds["G"] = _available(
            "G",
            w["G"],
            lin(g, D("-0.10"), D("0.10")),
            g=g,
            omzet_terbaru=t_new.sale,
            omzet_sebelumnya=t_prev.sale,
        )

    # E
    if off("E"):
        inds["E"] = _unavailable("E", w["E"], "dinonaktifkan di konfigurasi")
    elif hari_data < MIN_DAYS_PCE:
        inds["E"] = _unavailable("E", w["E"], _days_need(MIN_DAYS_PCE, hari_data))
    elif omzet <= 0:
        inds["E"] = _unavailable("E", w["E"], "butuh omzet lebih dari 0")
    else:
        assert opex_ratio is not None and hpp_ratio is not None
        s = (
            D("0.5") * lin(opex_ratio, D("0.40"), D("0.15"))
            + D("0.3") * lin(hpp_ratio, D("0.70"), D("0.35"))
            + D("0.2") * (HUNDRED - min(HUNDRED, D(25) * D(a_tinggi)))
        )
        inds["E"] = _available(
            "E", w["E"], s, opex_ratio=opex_ratio, hpp_ratio=hpp_ratio, a_tinggi=a_tinggi
        )

    # D
    if off("D"):
        inds["D"] = _unavailable("D", w["D"], "dinonaktifkan di konfigurasi")
    elif span < MIN_SPAN_D:
        inds["D"] = _unavailable("D", w["D"], f"butuh {MIN_SPAN_D} hari sejak catatan pertama")
    else:
        s = (
            D("0.6") * lin(r30, D("0.30"), D("0.90"))
            + D("0.2") * lin(D(streak), ZERO, D(14))
            + D("0.2") * lin(rasio_klas, D("0.5"), ONE)
        )
        inds["D"] = _available("D", w["D"], s, r30=r30, streak=streak, rasio_klasifikasi=rasio_klas)

    # B
    if off("B"):
        inds["B"] = _unavailable("B", w["B"], "dinonaktifkan di konfigurasi")
    elif hari_data < MIN_DAYS_B:
        inds["B"] = _unavailable("B", w["B"], _days_need(MIN_DAYS_B, hari_data))
    elif not profile.setup_lengkap:
        inds["B"] = _unavailable("B", w["B"], "setup utang belum diisi")
    else:
        dscr_score = HUNDRED if dscr is None else lin(dscr, ONE, D(2))
        s = D("0.6") * dscr_score + D("0.4") * lin(dar, D("0.7"), D("0.2"))
        inds["B"] = _available("B", w["B"], s, dscr=dscr, dar=dar, cicilan_bulanan=cicilan)

    # A
    if off("A"):
        inds["A"] = _unavailable("A", w["A"], "dinonaktifkan di konfigurasi")
    else:
        s = (
            D(30 * profile.nib_punya)
            + D(25 * profile.rekening_terpisah)
            + D(15 * profile.setup_lengkap)
            + D(30) * (ONE - clip((campur - D("0.02")) / D("0.18"), ZERO, ONE))
        )
        inds["A"] = _available(
            "A",
            w["A"],
            s,
            nib=profile.nib_punya,
            rekening_terpisah=profile.rekening_terpisah,
            setup_lengkap=profile.setup_lengkap,
            campur=campur,
        )

    ordered = tuple(inds[c] for c in INDICATOR_ORDER)
    active = [i for i in ordered if i.available and i.score is not None]
    n_ind = len(active)
    total_w = sum((i.weight for i in active), ZERO)
    if n_ind == 0 or total_w == 0:
        raw = ZERO
    else:
        raw = sum((i.weight * i.score for i in active if i.score is not None), ZERO) / total_w
    score = round_score(raw)
    category, color = score_category(score)

    conf = compute_confidence(hari_data, t30.hari_data, hari_w30, ledger.source_values, n_ind)
    breakeven = compute_breakeven(t90, t30, hari_w90, hari_w30, cicilan)
    return Diagnosis(
        as_of=as_of,
        score=score,
        category=category,
        color=color,
        is_provisional=n_ind < PROVISIONAL_BELOW,
        n_ind=n_ind,
        hari_data=hari_data,
        confidence=conf,
        indicators=ordered,
        breakeven=breakeven,
        metrics=metrics,
        diagnosis_awal=False,
    )


def _diagnosis_awal(profile: BusinessProfile, as_of: date, cfg: ScoringConfig) -> Diagnosis:
    """hari_data = 0: hanya A dan B dari profil dan setup (PRD 3.6, E1-01)."""
    aset = profile.opening_cash + profile.setup_assets + profile.stock_value
    res = diagnosis_awal(
        DiagnosisAwalInput(
            nib_punya=profile.nib_punya,
            rekening_terpisah=profile.rekening_terpisah,
            setup_lengkap=profile.setup_lengkap,
            total_utang=profile.setup_debt_remaining,
            total_aset=aset,
        )
    )
    w = cfg.weights
    inds: dict[str, IndicatorResult] = {}
    for code in INDICATOR_ORDER:
        if code == "A":
            inds[code] = _available(
                "A",
                w["A"],
                res.s_a0,
                nib=profile.nib_punya,
                rekening_terpisah=profile.rekening_terpisah,
                setup_lengkap=profile.setup_lengkap,
            )
        elif code == "B":
            inds[code] = _available(
                "B",
                w["B"],
                res.s_b0,
                dar=res.dar,
                total_utang=profile.setup_debt_remaining,
                total_aset=aset,
            )
        else:
            inds[code] = _unavailable(code, w[code], "butuh data transaksi")
    category, color = score_category(res.skor)
    conf = compute_confidence(0, 0, 0, {}, res.n_ind)
    return Diagnosis(
        as_of=as_of,
        score=res.skor,
        category=category,
        color=color,
        is_provisional=True,
        n_ind=res.n_ind,
        hari_data=0,
        confidence=conf,
        indicators=tuple(inds[c] for c in INDICATOR_ORDER),
        breakeven=None,
        metrics=None,
        diagnosis_awal=True,
    )


# Dipakai lapisan API untuk menyimpan masukan indikator sebagai JSON
def jsonable(value: Any) -> Any:
    if isinstance(value, Decimal):
        return str(value)
    if isinstance(value, dict):
        return {k: jsonable(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [jsonable(v) for v in value]
    return value


__all__ = [
    "BusinessProfile",
    "Breakeven",
    "Confidence",
    "Diagnosis",
    "IndicatorResult",
    "Metrics",
    "ScoringConfig",
    "compute_confidence",
    "diagnose",
    "jsonable",
    "score_category",
]
