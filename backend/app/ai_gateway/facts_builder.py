"""FactsBuilder berversi (PRD 4.1, 4.2, guardrail G1 dan G9).

Mengubah keluaran Rule Engine menjadi JSON `facts` untuk Tugas 2 sampai 5. Setiap fakta memuat
`value` (angka mentah) dan `display` (teks Indonesia siap pakai). Tidak ada nama, email, NIB,
nomor rekening, atau alamat; hanya agregat, nama kategori, dan nama produk. Keluaran divalidasi
terhadap JSON Schema di contracts/ai/ dan dijaga fixture di contracts/ai/fixtures/builder/.

Catatan batas: JSON untuk AI memakai bilangan bulat atau desimal biasa. Konversi dari Decimal
dilakukan hanya di sini, di tepi sistem; Rule Engine tetap Decimal.
"""

import re
from dataclasses import dataclass
from datetime import date
from decimal import Decimal
from typing import Any

from app.rule_engine.display import (
    months_display,
    percent_display,
    points_display,
    rupiah_display,
)
from app.rule_engine.growth import Projection
from app.rule_engine.reports import CashFlow, ProfitLoss

SCHEMA_VERSION = "1.0"
LOCALE = "id-ID"
MAX_INPUT_BYTES = 6 * 1024  # PRD 4.1: batas masukan 6 KB teks
MONTHS_ID = [
    "Januari",
    "Februari",
    "Maret",
    "April",
    "Mei",
    "Juni",
    "Juli",
    "Agustus",
    "September",
    "Oktober",
    "November",
    "Desember",
]
STAGE_TEMPLATE = [
    {"tahap": 1, "minggu": "1-4", "label": "Persiapan"},
    {"tahap": 2, "minggu": "5-8", "label": "Eksekusi"},
    {"tahap": 3, "minggu": "9-12", "label": "Evaluasi"},
]
_EMAIL = re.compile(r"[\w.+-]+@[\w-]+\.[\w.-]+")
_LONG_DIGITS = re.compile(r"\d{10,}")
_ID_KEYS = {"request_id", "problem_id"}


class PrivacyViolation(ValueError):
    """Facts memuat pola data pribadi (G9)."""


@dataclass(frozen=True)
class ProblemFact:
    """Ringkasan masalah untuk AI. Tanpa PII; angka pemicu sudah berupa teks `pemicu`."""

    rule_id: str
    title: str
    severity: str
    pemicu: str
    trigger_value: Decimal | None = None
    dampak_rp: int | None = None
    rank: int | None = None
    target_weeks: int | None = None
    problem_id: str | None = None


def _num(x: Decimal | int | float) -> int | float:
    if isinstance(x, (int, float)):
        return x
    return int(x) if x == x.to_integral_value() else float(x)


def fact(value: Decimal | int | str, display: str) -> dict[str, Any]:
    return {"value": value if isinstance(value, str) else _num(value), "display": display}


def period_label(start: date, end: date) -> str:
    last_day = (date(end.year + (end.month == 12), end.month % 12 + 1, 1)).toordinal() - 1
    if (
        start.day == 1
        and start.year == end.year
        and start.month == end.month
        and (end.toordinal() == last_day)
    ):
        return f"{MONTHS_ID[start.month - 1]} {start.year}"
    return (
        f"{start.day} {MONTHS_ID[start.month - 1]} {start.year} sampai "
        f"{end.day} {MONTHS_ID[end.month - 1]} {end.year}"
    )


def _period(start: date, end: date) -> dict[str, str]:
    return {"start": start.isoformat(), "end": end.isoformat(), "label": period_label(start, end)}


def assert_no_pii(payload: Any, forbidden: tuple[str, ...] = ()) -> None:
    """Pemeriksaan G9 terhadap seluruh teks dalam payload."""

    def walk(node: Any) -> None:
        if isinstance(node, dict):
            for k, v in node.items():
                if k not in _ID_KEYS:  # UUID teknis, bukan data pengguna
                    walk(v)
        elif isinstance(node, (list, tuple)):
            for v in node:
                walk(v)
        elif isinstance(node, str):
            if _EMAIL.search(node) or _LONG_DIGITS.search(node):
                raise PrivacyViolation("pola email atau nomor panjang ditemukan di facts")
            low = node.lower()
            for bad in forbidden:
                if bad and bad.lower() in low:
                    raise PrivacyViolation("teks identitas ditemukan di facts")

    walk(payload)


def _problem_entries(problems: list[ProblemFact], facts: dict[str, Any]) -> list[dict[str, Any]]:
    out = []
    for p in problems:
        key = f"{p.rule_id.lower()}_pemicu"
        facts[key] = fact(
            _num(p.trigger_value) if p.trigger_value is not None else p.pemicu, p.pemicu
        )
        refs = [key]
        if p.dampak_rp is not None:
            dkey = f"{p.rule_id.lower()}_dampak"
            facts[dkey] = fact(p.dampak_rp, rupiah_display(p.dampak_rp))
            refs.append(dkey)
        out.append(
            {"rule_id": p.rule_id, "title": p.title, "severity": p.severity, "fact_refs": refs}
        )
    return out


def _confidence(level: str, hari_data: int, label: str) -> dict[str, Any]:
    return {"level": level, "hari_data": hari_data, "display": label}


def _direction(delta: Decimal) -> str:
    return "naik" if delta > 0 else "turun" if delta < 0 else "tetap"


def build_period_facts(
    pl: ProfitLoss, prev_pl: ProfitLoss | None, cash: CashFlow, score: int
) -> dict[str, Any]:
    """Fakta periode (omzet, margin, kas, perbandingan dengan periode sebelumnya)."""
    facts: dict[str, Any] = {
        "omzet": fact(pl.omzet, rupiah_display(pl.omzet)),
        "hpp": fact(pl.hpp, rupiah_display(pl.hpp)),
        "laba_kotor": fact(pl.laba_kotor, rupiah_display(pl.laba_kotor)),
        "opex_total": fact(pl.opex_total, rupiah_display(pl.opex_total)),
        "laba_operasional": fact(pl.laba_operasional, rupiah_display(pl.laba_operasional)),
        "saldo_kas": fact(cash.saldo_akhir, rupiah_display(cash.saldo_akhir)),
        "burn_bulanan": fact(cash.burn_bulanan, rupiah_display(cash.burn_bulanan)),
        "runway": fact(
            _num(cash.runway_bulan) if cash.runway_bulan is not None else "tak terhingga",
            months_display(cash.runway_bulan),
        ),
        "skor": fact(score, str(score)),
    }
    if pl.gm is not None:
        facts["gm"] = fact(pl.gm, percent_display(pl.gm))
    if pl.nm is not None:
        facts["nm"] = fact(pl.nm, percent_display(pl.nm))
    if prev_pl is not None and prev_pl.omzet > 0:
        delta = (Decimal(pl.omzet) - Decimal(prev_pl.omzet)) / Decimal(prev_pl.omzet) * 100
        facts["omzet_prev"] = fact(prev_pl.omzet, rupiah_display(prev_pl.omzet))
        facts["omzet_delta"] = fact(delta, percent_display(abs(delta) / 100))
        facts["omzet_arah"] = fact(_direction(delta), _direction(delta))
        if pl.nm is not None and prev_pl.nm is not None:
            nm_delta = (pl.nm - prev_pl.nm) * 100
            facts["nm_prev"] = fact(prev_pl.nm, percent_display(prev_pl.nm))
            facts["nm_delta"] = fact(nm_delta, points_display(pl.nm - prev_pl.nm))
            facts["nm_arah"] = fact(_direction(nm_delta), _direction(nm_delta))
    return facts


def build_narrative_input(
    request_id: str,
    start: date,
    end: date,
    pl: ProfitLoss,
    prev_pl: ProfitLoss | None,
    cash: CashFlow,
    score: int,
    confidence_level: str,
    hari_data: int,
    confidence_label: str,
    problems: list[ProblemFact],
) -> dict[str, Any]:
    """Masukan Tugas 2 (Analisis Naratif)."""
    facts = build_period_facts(pl, prev_pl, cash, score)
    payload = {
        "request_id": request_id,
        "task": "narrative",
        "schema_version": SCHEMA_VERSION,
        "locale": LOCALE,
        "period": _period(start, end),
        "confidence": _confidence(confidence_level, hari_data, confidence_label),
        "facts": facts,
        "problems": _problem_entries(problems, facts),
    }
    assert_no_pii(payload)
    return payload


def build_action_plan_input(problems: list[ProblemFact]) -> dict[str, Any]:
    """Masukan Tugas 3: maksimal 5 masalah teratas dengan peringkat dan target dari kode."""
    entries = []
    for p in sorted((x for x in problems if x.rank is not None), key=lambda x: x.rank or 0)[:5]:
        facts: dict[str, Any] = {"pemicu": fact(p.pemicu, p.pemicu)}
        if p.dampak_rp is not None:
            facts["dampak"] = fact(p.dampak_rp, rupiah_display(p.dampak_rp))
        entries.append(
            {
                "problem_id": p.problem_id or p.rule_id,
                "rule_id": p.rule_id,
                "title": p.title,
                "severity": p.severity,
                "rank": p.rank,
                "target_weeks": p.target_weeks,
                "facts": facts,
            }
        )
    payload = {
        "task": "action_plan",
        "schema_version": SCHEMA_VERSION,
        "locale": LOCALE,
        "constraints": {"max_cards": 5, "max_steps_per_card": 3, "max_title_chars": 60},
        "problems": entries,
    }
    assert_no_pii(payload)
    return payload


def build_consult_input(
    question: str,
    history: list[dict[str, str]],
    start: date,
    end: date,
    score: int,
    category: str,
    confidence_level: str,
    hari_data: int,
    confidence_label: str,
    facts: dict[str, Any],
    problems: list[ProblemFact],
) -> dict[str, Any]:
    """Masukan Tugas 4. Hanya ringkasan; tidak pernah data mentah (PRD F-02)."""
    facts = dict(facts)
    snapshot = {
        "period": _period(start, end),
        "confidence": _confidence(confidence_level, hari_data, confidence_label),
        "score": {"value": score, "category": category, "display": str(score)},
        "facts": facts,
        "problems": _problem_entries(problems, facts),
    }
    payload = {
        "task": "consult",
        "schema_version": SCHEMA_VERSION,
        "locale": LOCALE,
        "question": question,
        "history": history[-6:],
        "allowed_scope": ["laporan", "skor", "masalah", "katalog", "stok", "growth_planner"],
        "snapshot": snapshot,
    }
    assert_no_pii({k: v for k, v in payload.items() if k != "question"})
    return payload


def build_growth_input(goal: str, gate_met: bool, proj: Projection) -> dict[str, Any]:
    """Masukan Tugas 5: semua angka dari Proyeksi Modal; AI hanya menyusun rencana."""
    computed: dict[str, Any] = {
        "investasi_min": fact(proj.investasi_min, rupiah_display(proj.investasi_min)),
        "investasi_maks": fact(proj.investasi_maks, rupiah_display(proj.investasi_maks)),
        "modal_kerja_min": fact(proj.mk_min, rupiah_display(proj.mk_min)),
        "modal_kerja_maks": fact(proj.mk_maks, rupiah_display(proj.mk_maks)),
        "kebutuhan_min": fact(proj.kebutuhan_min, rupiah_display(proj.kebutuhan_min)),
        "kebutuhan_maks": fact(proj.kebutuhan_maks, rupiah_display(proj.kebutuhan_maks)),
    }
    if proj.payback_min is not None and proj.payback_maks is not None:
        computed["payback_min"] = fact(proj.payback_min, months_display(proj.payback_min))
        computed["payback_maks"] = fact(proj.payback_maks, months_display(proj.payback_maks))
    payload = {
        "task": "growth_plan",
        "schema_version": SCHEMA_VERSION,
        "locale": LOCALE,
        "goal": goal,
        "gate": {"met": gate_met, "skor_min": fact(75, "75")},
        "computed": computed,
        "stage_template": STAGE_TEMPLATE,
    }
    assert_no_pii(payload)
    return payload
