"""Proyeksi Modal Berentang dan Gerbang Kesiapan (PRD 2.3 dan 3.10, Modul F).

Python murni dengan Decimal, tanpa akses database. Semua angka dihitung di sini; AI hanya
menyusun kalimat dari hasilnya.
"""

from collections.abc import Sequence
from dataclasses import dataclass, field
from datetime import date, timedelta
from decimal import Decimal
from typing import Any

from app.rule_engine.display import percent_display
from app.rule_engine.money import ZERO, clip, rupiah
from app.rule_engine.problems import GATE_RULES, RULE_TITLES
from app.rule_engine.scoring import Diagnosis
from app.rule_engine.windows import Ledger

D = Decimal

GOALS = ("tambah_alat", "buka_cabang", "tambah_stok")
GATE_SCORE_MIN = 75
MIN_DAYS_PER_WINDOW = 10


@dataclass(frozen=True)
class Assumptions:
    mk_min_bulan: Decimal = D(1)
    mk_maks_bulan: Decimal = D(2)
    cadangan: Decimal = D("0.10")
    u_rendah: Decimal | None = None  # None = turunkan dari g_m
    u_tinggi: Decimal | None = None


@dataclass(frozen=True)
class Projection:
    goal: str
    investasi_min: int
    investasi_maks: int
    burn_bulanan: int
    mk_min: int
    mk_maks: int
    kebutuhan_min: int
    kebutuhan_maks: int
    omzet_w30: int
    cmr: Decimal | None
    g_m: Decimal | None
    u_rendah: Decimal | None
    u_tinggi: Decimal | None
    delta_k_rendah: int | None
    delta_k_tinggi: int | None
    payback_min: Decimal | None  # bulan
    payback_maks: Decimal | None
    payback_note: str | None
    warnings: tuple[str, ...]
    assumptions: tuple[dict[str, Any], ...] = field(default_factory=tuple)


def average_monthly_growth(ledger: Ledger, as_of: date) -> Decimal | None:
    """g_m = rata-rata g dari maksimal 3 jendela 30 hari terakhir (g terhadap jendela sebelumnya).

    Jendela dihitung hanya bila kedua jendela penuh dalam data dan masing-masing punya
    >= 10 hari data, dan omzet jendela sebelumnya > 0 (sama dengan syarat indikator G)."""
    span = ledger.span_days(as_of)
    gs: list[Decimal] = []
    for j in range(3):
        if span < 30 * (j + 2):
            break
        new_end = as_of - timedelta(days=30 * j)
        prev_end = new_end - timedelta(days=30)
        new = ledger.totals(new_end - timedelta(days=29), new_end)
        prev = ledger.totals(prev_end - timedelta(days=29), prev_end)
        if new.hari_data < MIN_DAYS_PER_WINDOW or prev.hari_data < MIN_DAYS_PER_WINDOW:
            continue
        if prev.sale <= 0:
            continue
        gs.append((D(new.sale) - D(prev.sale)) / D(prev.sale))
    return sum(gs, ZERO) / D(len(gs)) if gs else None


def project(
    goal: str,
    investasi_min: int,
    investasi_maks: int,
    diag: Diagnosis,
    g_m: Decimal | None,
    assumptions: Assumptions | None = None,
) -> Projection:
    if goal not in GOALS:
        raise ValueError(f"tujuan tidak dikenal: {goal}")
    if investasi_min <= 0 or investasi_maks < investasi_min:
        raise ValueError("kisaran investasi tidak valid")
    a = assumptions or Assumptions()
    m = diag.metrics
    burn = m.burn_bulanan if m is not None else 0
    omzet_w30 = m.omzet_w30 if m is not None else 0
    cmr = diag.breakeven.cmr if diag.breakeven is not None else None

    mk_min = rupiah(a.mk_min_bulan * D(burn))
    mk_maks = rupiah(a.mk_maks_bulan * D(burn))
    factor = D(1) + a.cadangan
    kebutuhan_min = rupiah(factor * (D(investasi_min) + D(mk_min)))
    kebutuhan_maks = rupiah(factor * (D(investasi_maks) + D(mk_maks)))

    u_rendah = a.u_rendah
    u_tinggi = a.u_tinggi
    if g_m is not None:
        if u_rendah is None:
            u_rendah = clip(D("0.5") * g_m, D("0.02"), D("0.15"))
        if u_tinggi is None:
            u_tinggi = clip(D("1.5") * g_m, D("0.05"), D("0.30"))

    warnings: list[str] = []
    note: str | None = None
    dk_rendah = dk_tinggi = None
    pb_min = pb_maks = None
    if cmr is None or cmr <= 0:
        note = "tidak dapat dihitung: margin kontribusi belum positif"
    elif u_rendah is None or u_tinggi is None:
        note = "tidak dapat dihitung: belum cukup riwayat pertumbuhan omzet"
    elif omzet_w30 <= 0:
        note = "tidak dapat dihitung: belum ada omzet 30 hari terakhir"
    else:
        dk_rendah_dec = D(omzet_w30) * u_rendah * cmr
        dk_tinggi_dec = D(omzet_w30) * u_tinggi * cmr
        dk_rendah, dk_tinggi = rupiah(dk_rendah_dec), rupiah(dk_tinggi_dec)
        if dk_rendah_dec <= 0 or dk_tinggi_dec <= 0:
            note = "tidak dapat dihitung: tambahan arus kas tidak positif"
        else:
            pb_min = D(investasi_min) / dk_tinggi_dec
            pb_maks = D(investasi_maks) / dk_rendah_dec
    if g_m is not None and g_m < 0:
        warnings.append("Tren omzet tiga bulan terakhir menurun; baca payback dengan hati-hati.")

    def entry(key: str, label: str, value: Decimal, display: str) -> dict[str, Any]:
        return {"key": key, "label": label, "value": str(value), "display": display}

    items = [
        entry(
            "mk_min_bulan",
            "Modal kerja minimum (bulan pengeluaran)",
            a.mk_min_bulan,
            f"{a.mk_min_bulan} bulan",
        ),
        entry(
            "mk_maks_bulan",
            "Modal kerja maksimum (bulan pengeluaran)",
            a.mk_maks_bulan,
            f"{a.mk_maks_bulan} bulan",
        ),
        entry("cadangan", "Cadangan", a.cadangan, percent_display(a.cadangan, 0)),
    ]
    if u_rendah is not None:
        items.append(
            entry(
                "u_rendah",
                "Kenaikan omzet bulanan, skenario rendah",
                u_rendah,
                percent_display(u_rendah),
            )
        )
    if u_tinggi is not None:
        items.append(
            entry(
                "u_tinggi",
                "Kenaikan omzet bulanan, skenario tinggi",
                u_tinggi,
                percent_display(u_tinggi),
            )
        )
    assumption_list = tuple(items)
    return Projection(
        goal=goal,
        investasi_min=investasi_min,
        investasi_maks=investasi_maks,
        burn_bulanan=burn,
        mk_min=mk_min,
        mk_maks=mk_maks,
        kebutuhan_min=kebutuhan_min,
        kebutuhan_maks=kebutuhan_maks,
        omzet_w30=omzet_w30,
        cmr=cmr,
        g_m=g_m,
        u_rendah=u_rendah,
        u_tinggi=u_tinggi,
        delta_k_rendah=dk_rendah,
        delta_k_tinggi=dk_tinggi,
        payback_min=pb_min,
        payback_maks=pb_maks,
        payback_note=note,
        warnings=tuple(warnings),
        assumptions=assumption_list,
    )


@dataclass(frozen=True)
class GateResult:
    met: bool
    reasons: tuple[str, ...]


def evaluate_gate(
    score: int, confidence_level: str, open_problems: Sequence[tuple[str, str]]
) -> GateResult:
    """Jalur 'Ya' bila skor >= 75, confidence Tinggi, dan tak ada masalah Tinggi terbuka dari
    R05, R06, R07. `open_problems` = (rule_id, severity) berstatus aktif atau diabaikan."""
    reasons: list[str] = []
    if score < GATE_SCORE_MIN:
        reasons.append(f"Skor {score} belum mencapai {GATE_SCORE_MIN}.")
    if confidence_level != "Tinggi":
        reasons.append(f"Keyakinan data masih {confidence_level}, perlu Tinggi.")
    for rule_id in GATE_RULES:
        if any(r == rule_id and sev == "Tinggi" for r, sev in open_problems):
            reasons.append(f'Masalah "{RULE_TITLES[rule_id]}" (severity Tinggi) masih terbuka.')
    return GateResult(met=not reasons, reasons=tuple(reasons))
