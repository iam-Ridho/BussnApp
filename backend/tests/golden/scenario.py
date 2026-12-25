"""Skenario deterministik untuk fixture FactsBuilder: dataset golden 30 (omzet dan margin turun)."""

from datetime import date
from typing import Any

from app.ai_gateway import facts_builder as fb
from app.api.ai import _period_ledger_facts
from app.rule_engine import reports
from app.rule_engine.growth import average_monthly_growth, project
from app.rule_engine.problems import Problem, evaluate_problems
from app.rule_engine.scoring import BusinessProfile, diagnose
from tests.golden.test_golden import ALL_FILES, _build_ledger, _load

REQUEST_ID = "00000000-0000-4000-8000-000000000001"


def problem_fact(p: Problem) -> fb.ProblemFact:
    return fb.ProblemFact(
        rule_id=p.rule_id, title=p.title, severity=p.severity,
        pemicu=str(p.facts["pemicu"]), trigger_value=p.trigger_value, dampak_rp=p.dampak_rp,
        rank=p.rank, target_weeks=p.target_weeks, problem_id=f"prob-{p.rule_id.lower()}",
    )


def build_all() -> dict[str, dict[str, Any]]:
    path = next(p for p in ALL_FILES if p.name.startswith("30_"))
    ds = _load(path)
    ledger = _build_ledger(ds)
    profile = BusinessProfile(**ds["profile"])
    as_of = date.fromisoformat(ds["as_of"])
    diag = diagnose(ledger, profile, as_of)
    problems = evaluate_problems(ledger, profile, diag, as_of)
    start, end = date(2026, 11, 1), date(2026, 11, 30)
    pl, prev = _period_ledger_facts(ledger, start, end)
    cash = reports.cash_flow(ledger, start, end, profile.opening_cash)
    pf = [problem_fact(p) for p in problems]
    narrative = fb.build_narrative_input(
        REQUEST_ID, start, end, pl, prev, cash, diag.score, diag.confidence.level,
        diag.hari_data, diag.confidence.label, pf,
    )
    consult = fb.build_consult_input(
        "Kenapa untung bulan ini turun?", [], start, end, diag.score, diag.category,
        diag.confidence.level, diag.hari_data, diag.confidence.label,
        fb.build_period_facts(pl, prev, cash, diag.score), pf,
    )
    g_m = average_monthly_growth(ledger, as_of)
    proj = project("tambah_alat", 10_000_000, 20_000_000, diag, g_m)
    return {
        "task2_narrative.input.json": narrative,
        "task3_action_plan.input.json": fb.build_action_plan_input(pf),
        "task4_consult.input.json": consult,
        "task5_growth_plan.input.json": fb.build_growth_input("tambah_alat", False, proj),
    }
