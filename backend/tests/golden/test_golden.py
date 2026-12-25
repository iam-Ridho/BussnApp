"""Golden test Rule Engine (PRD 8.3, K7): dataset 1-20 untuk laporan, skor, confidence, runway,
dan break-even.

Setiap berkas di datasets/ memuat masukan ringkas (blok hari), nilai harapan yang diturunkan
DENGAN TANGAN dari rumus PRD (lihat kolom `derivation`), dan diuji ke keluaran Rule Engine.
Nilai harapan sengaja bukan salinan keluaran kode: bila rumus berubah, tes ini harus gagal dan
perubahannya harus ditinjau (idealnya oleh ahli keuangan, PRD 3.6).
"""

import json
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

import pytest

from app.rule_engine import reports
from app.rule_engine.anomalies import evaluate_a01, evaluate_a02
from app.rule_engine.growth import Assumptions, average_monthly_growth, evaluate_gate, project
from app.rule_engine.money import round_places, round_score
from app.rule_engine.problems import ProductWindow, evaluate_problems
from app.rule_engine.scoring import (
    INDICATOR_ORDER,
    BusinessProfile,
    ScoringConfig,
    diagnose,
)
from app.rule_engine.windows import DayRecord, Ledger

DATASET_DIR = Path(__file__).parent / "datasets"
ALL_FILES = sorted(DATASET_DIR.glob("*.json"))
FILES = [p for p in ALL_FILES if json.loads(p.read_text(encoding="utf-8")).get("kind") != "a02"]
A02_FILES = [p for p in ALL_FILES if p not in FILES]
DECIMAL_FIELDS = ("catalog_hpp", "catalog_units", "catalog_margin")


def _load(path: Path) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    if "extends" in data:
        base_path = next(p for p in ALL_FILES if p.name.startswith(f"{data['extends']:02d}_"))
        base = _load(base_path)
        merged = {**base, **{k: v for k, v in data.items() if k not in ("extends", "expected")}}
        merged["expected"] = data["expected"]
        return merged
    return data


def _build_ledger(ds: dict) -> Ledger:
    records: list[DayRecord] = []
    for block in ds["days"]:
        start, end = date.fromisoformat(block["from"]), date.fromisoformat(block["to"])
        fields = {k: v for k, v in block.items() if k not in ("from", "to", "every")}
        for name in DECIMAL_FIELDS:
            if name in fields:
                fields[name] = Decimal(fields[name])
        cursor = start
        while cursor <= end:
            records.append(DayRecord(day=cursor, **fields))
            cursor += timedelta(days=block["every"])
    records.sort(key=lambda r: r.day)
    return Ledger(records=tuple(records), source_values=ds.get("source_values", {}))


def _is_number(text: str) -> bool:
    try:
        Decimal(text)
    except ArithmeticError:
        return False
    return True


def _eq(actual, expected, label: str) -> None:
    if expected is None:
        assert actual is None, f"{label}: harapan None, dapat {actual!r}"
    elif isinstance(expected, str) and not _is_number(expected):
        assert actual == expected, f"{label}: harapan {expected!r}, dapat {actual!r}"
    elif isinstance(expected, str):
        assert actual is not None, f"{label}: harapan {expected}, dapat None"
        places = len(expected.split(".")[1]) if "." in expected else 0
        got = round_places(Decimal(actual), places)
        assert got == Decimal(expected), f"{label}: harapan {expected}, dapat {got}"
    else:
        assert actual == expected, f"{label}: harapan {expected!r}, dapat {actual!r}"


def test_ada_41_dataset_dan_semuanya_punya_derivasi():
    assert len(ALL_FILES) == 41
    for path in ALL_FILES:
        data = json.loads(path.read_text(encoding="utf-8"))
        assert data.get("derivation"), f"{path.name} belum punya derivasi tangan"
        assert data.get("expected") or data.get("cases"), f"{path.name} belum punya harapan"


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_golden(path: Path):
    ds = _load(path)
    exp = ds["expected"]
    ledger = _build_ledger(ds)
    profile = BusinessProfile(**ds["profile"])
    as_of = date.fromisoformat(ds["as_of"])
    enabled = {**dict.fromkeys(INDICATOR_ORDER, True), **ds.get("enabled", {})}
    diag = diagnose(ledger, profile, as_of, ScoringConfig(enabled=enabled))

    for key in ("score", "category", "is_provisional", "n_ind", "hari_data", "diagnosis_awal"):
        if key in exp:
            assert getattr(diag, key) == exp[key], f"{key}: {getattr(diag, key)!r} != {exp[key]!r}"

    if "confidence" in exp:
        c = exp["confidence"]
        for key in ("level", "label", "capped"):
            if key in c:
                assert getattr(diag.confidence, key) == c[key], f"confidence.{key}"
        if "k" in c:
            _eq(diag.confidence.k, c["k"], "confidence.k")

    by_code = {i.code: i for i in diag.indicators}
    for code, expected_score in exp.get("indicators", {}).items():
        ind = by_code[code]
        if expected_score is None:
            assert not ind.available, f"indikator {code} seharusnya tidak dihitung"
        else:
            assert ind.available and ind.score is not None, f"indikator {code} tidak dihitung"
            assert round_score(ind.score) == expected_score, (
                f"indikator {code}: {ind.score} dibulatkan {round_score(ind.score)} "
                f"!= {expected_score}"
            )
    for code, fragment in exp.get("unavailable", {}).items():
        assert fragment in (by_code[code].missing_requirement or ""), f"alasan {code}"

    for name, expected in exp.get("metrics", {}).items():
        assert diag.metrics is not None
        _eq(getattr(diag.metrics, name), expected, f"metrics.{name}")

    if "breakeven" in exp:
        be = diag.breakeven
        if exp["breakeven"] is None:
            assert be is None
        else:
            assert be is not None
            for name, expected in exp["breakeven"].items():
                _eq(getattr(be, name), expected, f"breakeven.{name}")

    if "profit_loss" in exp:
        e = exp["profit_loss"]
        start, end = (date.fromisoformat(d) for d in e["period"])
        pl = reports.profit_loss(ledger.totals(start, end))
        for name, expected in e.items():
            if name != "period":
                _eq(getattr(pl, name), expected, f"profit_loss.{name}")

    if "cash_flow" in exp:
        e = exp["cash_flow"]
        start, end = (date.fromisoformat(d) for d in e["period"])
        cf = reports.cash_flow(ledger, start, end, profile.opening_cash)
        for name, expected in e.items():
            if name != "period":
                _eq(getattr(cf, name), expected, f"cash_flow.{name}")

    if "balance_sheet" in exp:
        e = exp["balance_sheet"]
        cum = ledger.totals(None, date.fromisoformat(e["as_of"]))
        bs = reports.balance_sheet(
            profile.opening_cash, profile.setup_assets, profile.setup_debt_remaining,
            profile.stock_value, cum,
        )
        for name, expected in e.items():
            if name != "as_of":
                _eq(getattr(bs, name), expected, f"balance_sheet.{name}")


    problems = None
    if any(k in exp for k in ("problems", "gate")):
        products = tuple(
            ProductWindow(x["name"], x["omzet_w30"], Decimal(x["margin_pct"]))
            for x in ds.get("products", [])
        )
        problems = evaluate_problems(ledger, profile, diag, as_of, products)

    if "problems" in exp:
        assert problems is not None
        got = [(p.rule_id, p.rank) for p in problems]
        want = [(e["rule_id"], e["rank"]) for e in exp["problems"]]
        assert got == want, f"daftar masalah: {got} != {want}"
        for p, e in zip(problems, exp["problems"], strict=True):
            for name, expected in e.items():
                if name != "rule_id":
                    _eq(getattr(p, name), expected, f"problem {p.rule_id}.{name}")

    if "gate" in exp:
        assert problems is not None
        open_problems = [(p.rule_id, p.severity) for p in problems]
        gate = evaluate_gate(diag.score, diag.confidence.level, open_problems)
        assert gate.met == exp["gate"]["met"]
        assert list(gate.reasons) == exp["gate"]["reasons"]

    if "anomalies" in exp:
        found = evaluate_a01(ledger, as_of)
        assert [(a.code, a.severity, a.event_key) for a in found] == [
            (e["code"], e["severity"], e["event_key"]) for e in exp["anomalies"]
        ]
        for a, e in zip(found, exp["anomalies"], strict=True):
            _eq(a.trigger_value, e["trigger_value"], f"anomali {a.event_key}")

    if "projection" in exp:
        spec = ds["projection"]
        assum = spec.get("assumptions")
        proj = project(
            spec["goal"], spec["investasi_min"], spec["investasi_maks"], diag,
            average_monthly_growth(ledger, as_of),
            Assumptions(**{k: Decimal(str(v)) for k, v in assum.items()}) if assum else None,
        )
        for name, expected in exp["projection"].items():
            actual = getattr(proj, name)
            if name == "warnings":
                actual = list(actual)
            _eq(actual, expected, f"projection.{name}")


@pytest.mark.parametrize("path", A02_FILES, ids=lambda p: p.stem)
def test_golden_a02(path: Path):
    ds = json.loads(path.read_text(encoding="utf-8"))
    for case in ds["cases"]:
        got = evaluate_a02(case["new"], case["previous"], "Item", "Toko")
        if case["severity"] is None:
            assert got is None, f"{case}: seharusnya tidak ada anomali, dapat {got}"
        else:
            assert got is not None, f"{case}: seharusnya ada anomali"
            assert got.severity == case["severity"], case
            _eq(got.facts["kenaikan"], case["kenaikan"], f"kenaikan {case}")


@pytest.mark.parametrize("path", FILES, ids=lambda p: p.stem)
def test_golden_deterministik(path: Path):
    """Masukan sama menghasilkan skor, confidence, dan masukan indikator yang sama persis."""
    ds = _load(path)
    ledger = _build_ledger(ds)
    profile = BusinessProfile(**ds["profile"])
    as_of = date.fromisoformat(ds["as_of"])
    a = diagnose(ledger, profile, as_of)
    b = diagnose(ledger, profile, as_of)
    assert a == b
