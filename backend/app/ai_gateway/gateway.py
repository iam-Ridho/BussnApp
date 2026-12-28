"""AI Gateway (PRD 4.1, 4.4, 4.5).

Alur `generate`: validasi masukan -> cache (G8) -> penyedia (timeout 8 detik, satu pengulangan)
-> JSON Schema (G3, satu perbaikan) -> validator numerik G2 dan rujukan fakta G4 -> template
tetap bila gagal (G7). Setiap permintaan dicatat di `ai_events` dengan hash prompt, bukan isi.

Hanya tugas Naratif (Tugas 2) yang terhubung di Tahap 4; Tugas 3 sampai 5 ditambahkan di Tahap 5
dengan menambah entri pada TASK_SPECS.
"""

import asyncio
import hashlib
import json
import time as time_module
from collections.abc import Callable
from dataclasses import dataclass
from datetime import datetime, time
from functools import cache
from pathlib import Path
from typing import Any
from uuid import UUID
from zoneinfo import ZoneInfo

import jsonschema
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.ai_gateway.numbers import collect_allowed_numbers, missing_refs, numeric_violations
from app.ai_gateway.prompts import PROMPT_VERSIONS, SYSTEM_PROMPTS
from app.ai_gateway.providers import AIProvider, ProviderError
from app.ai_gateway.scope import forbidden_phrases
from app.ai_gateway.templates import (
    FALLBACK_LABEL,
    action_plan_template,
    consult_unavailable,
    growth_plan_template,
    narrative_template,
)
from app.core.db import plain_session
from app.core.errors import AppError

# backend/app/ai_gateway/gateway.py -> parents[3] = root repo
CONTRACT_DIR = Path(__file__).resolve().parents[3] / "contracts" / "ai"

CHAT_DAILY_LIMIT = 30  # pesan chat per pengguna per hari (satu pengguna = satu usaha di MVP)
SCAN_DAILY_LIMIT = 100  # pindai struk per usaha per hari
DAILY_LIMITS = {"consult": CHAT_DAILY_LIMIT, "ocr_receipt": SCAN_DAILY_LIMIT}

TASK_SCHEMAS = {
    "receipt": ("task1_receipt.output.schema.json",),
    "narrative": ("task2_narrative.input.schema.json", "task2_narrative.output.schema.json"),
    "action_plan": ("task3_action_plan.input.schema.json", "task3_action_plan.output.schema.json"),
    "consult": ("task4_consult.input.schema.json", "task4_consult.output.schema.json"),
    "growth_plan": ("task5_growth_plan.input.schema.json", "task5_growth_plan.output.schema.json"),
}


@cache
def load_schema(filename: str) -> dict[str, Any]:
    return json.loads((CONTRACT_DIR / filename).read_text(encoding="utf-8"))


def validate_payload(filename: str, payload: Any) -> None:
    """Validasi ketat (G3). Melempar jsonschema.ValidationError bila tidak sesuai."""
    jsonschema.validate(payload, load_schema(filename))


async def ensure_ai_consent(user_id: UUID) -> None:
    """Persetujuan terbaru untuk `ai_processing` harus granted (PRD A-03, 4.5)."""
    async with plain_session() as s:
        granted = (
            await s.execute(
                text(
                    "SELECT granted FROM consents WHERE user_id = :uid AND type = 'ai_processing' "
                    "ORDER BY created_at DESC LIMIT 1"
                ),
                {"uid": user_id},
            )
        ).scalar_one_or_none()
    if not granted:
        raise AppError(
            403,
            "AI_CONSENT_REQUIRED",
            "Fitur AI membutuhkan persetujuan pemrosesan AI. Laporan dan skor tetap berjalan.",
        )


async def check_daily_limit(s: AsyncSession, task: str, timezone: str = "Asia/Makassar") -> None:
    """Tolak dengan AI_RATE_LIMIT bila pemakaian hari ini (zona waktu usaha) sudah di batas.

    Dipanggil di dalam tenant_session sehingga hanya menghitung baris ai_events usaha itu."""
    limit = DAILY_LIMITS.get(task)
    if limit is None:
        return
    tz = ZoneInfo(timezone)
    start = datetime.combine(datetime.now(tz).date(), time.min, tzinfo=tz)
    used = (
        await s.execute(
            text("SELECT count(*) FROM ai_events WHERE task = :t AND created_at >= :start"),
            {"t": task, "start": start},
        )
    ).scalar_one()
    if used >= limit:
        raise AppError(
            429,
            "AI_RATE_LIMIT",
            f"Batas pemakaian harian ({limit}) tercapai. Coba lagi besok.",
        )


async def has_ai_consent(user_id: UUID) -> bool:
    """Versi tidak melempar dari `ensure_ai_consent`: untuk fitur yang jatuh ke template."""
    try:
        await ensure_ai_consent(user_id)
    except AppError:
        return False
    return True


# --------------------------------------------------------------------------- generate

PROVIDER_TIMEOUT_SECONDS = 15
MAX_INPUT_BYTES = 6 * 1024
NARRATIVE_MAX_WORDS = 120


@dataclass(frozen=True)
class TaskSpec:
    input_schema: str
    output_schema: str
    template: Callable[[dict[str, Any]], dict[str, Any]]
    texts: Callable[[dict[str, Any]], list[str]]
    ref_groups: Callable[[dict[str, Any]], list[list[str]]]
    fact_keys: Callable[[dict[str, Any]], set[str]]
    extra_check: Callable[[dict[str, Any], dict[str, Any]], list[str]]


def _narrative_extra(payload: dict[str, Any], out: dict[str, Any]) -> list[str]:
    words = len(out["narrative"].split())
    problems = []
    if words > NARRATIVE_MAX_WORDS:
        problems.append(f"narasi {words} kata, batas {NARRATIVE_MAX_WORDS}")
    if any(not h["fact_refs"] for h in out["highlights"]):
        problems.append("sorotan tanpa fact_refs")
    return problems


def _action_plan_extra(payload: dict[str, Any], out: dict[str, Any]) -> list[str]:
    problems = {p["problem_id"]: p for p in payload["problems"]}
    issues: list[str] = []
    seen: set[str] = set()
    for card in out["cards"]:
        pid = card["problem_id"]
        if pid not in problems:
            issues.append(f"problem_id tidak dikenal: {pid}")
            continue
        if pid in seen:
            issues.append(f"kartu ganda untuk {pid}")
        seen.add(pid)
        if not card["fact_refs"]:
            issues.append(f"kartu {pid} tanpa fact_refs")
        bad = missing_refs(card["fact_refs"], set(problems[pid]["facts"]))
        if bad:
            issues.append(f"fact_refs bukan milik masalah {pid}: {', '.join(bad)}")
    if len(out["cards"]) > len(payload["problems"]):
        issues.append("jumlah kartu melebihi jumlah masalah")
    return issues


def _consult_extra(payload: dict[str, Any], out: dict[str, Any]) -> list[str]:
    issues: list[str] = []
    if not out["answer"].strip():
        issues.append("answer tidak boleh kosong")
    if out["scope"] == "in_scope":
        if not out["fact_refs"]:
            issues.append("jawaban in_scope tanpa fact_refs")
        if out["refusal_reason"]:
            issues.append("in_scope tidak boleh punya refusal_reason")
    elif not out["refusal_reason"]:
        issues.append("out_of_scope wajib punya refusal_reason")
    return issues


def _growth_extra(payload: dict[str, Any], out: dict[str, Any]) -> list[str]:
    issues: list[str] = []
    want = [(s["tahap"], s["minggu"]) for s in payload["stage_template"]]
    got = [(s["tahap"], s["minggu"]) for s in out["stages"]]
    if want != got:
        issues.append("tahap tidak sesuai stage_template")
    if "perkiraan" not in out["caveat"].lower():
        issues.append("caveat harus menyebut bahwa rentang adalah perkiraan")
    if any(not s["fact_refs"] for s in out["stages"]):
        issues.append("tahap tanpa fact_refs")
    return issues


TASK_SPECS: dict[str, TaskSpec] = {
    "narrative": TaskSpec(
        input_schema="task2_narrative.input.schema.json",
        output_schema="task2_narrative.output.schema.json",
        template=narrative_template,
        texts=lambda o: [o["narrative"], o["caveat"], *[h["text"] for h in o["highlights"]]],
        ref_groups=lambda o: [h["fact_refs"] for h in o["highlights"]],
        fact_keys=lambda i: set(i["facts"]),
        extra_check=_narrative_extra,
    ),
    "action_plan": TaskSpec(
        input_schema="task3_action_plan.input.schema.json",
        output_schema="task3_action_plan.output.schema.json",
        template=action_plan_template,
        texts=lambda o: [t for c in o["cards"] for t in [c["title"], c["why"], *c["steps"]]],
        ref_groups=lambda o: [],  # dicek per kartu di extra_check
        fact_keys=lambda i: {k for p in i["problems"] for k in p["facts"]},
        extra_check=_action_plan_extra,
    ),
    "consult": TaskSpec(
        input_schema="task4_consult.input.schema.json",
        output_schema="task4_consult.output.schema.json",
        template=lambda _payload: consult_unavailable(),
        texts=lambda o: [o["answer"]],
        ref_groups=lambda o: [o["fact_refs"]],
        fact_keys=lambda i: set(i["snapshot"]["facts"]),
        extra_check=_consult_extra,
    ),
    "growth_plan": TaskSpec(
        input_schema="task5_growth_plan.input.schema.json",
        output_schema="task5_growth_plan.output.schema.json",
        template=growth_plan_template,
        texts=lambda o: [
            o["ringkasan"],
            o["caveat"],
            *[
                t
                for s in o["stages"]
                for t in [s["tujuan"], s["indikator_keberhasilan"], *s["aktivitas"]]
            ],
        ],
        ref_groups=lambda o: [s["fact_refs"] for s in o["stages"]],
        fact_keys=lambda i: set(i["computed"]) | {"gate.skor_min"},
        extra_check=_growth_extra,
    ),
}


@dataclass(frozen=True)
class GatewayResult:
    output: dict[str, Any]
    fallback_used: bool
    fallback_reason: str | None
    cached: bool

    @property
    def label(self) -> str | None:
        return FALLBACK_LABEL if self.fallback_used else None


def _canonical(payload: Any) -> str:
    return json.dumps(payload, sort_keys=True, ensure_ascii=False, separators=(",", ":"))


def prompt_hash(task: str, payload: dict[str, Any]) -> str:
    raw = SYSTEM_PROMPTS[task] + _canonical(payload)
    return hashlib.sha256(raw.encode()).hexdigest()


def semantic_problems(
    spec: TaskSpec, payload: dict[str, Any], out: dict[str, Any], user_text: str = ""
) -> tuple[list[str], list[str]]:
    """(pelanggaran angka G2, masalah lain: rujukan G4, batas kata)."""
    allowed = collect_allowed_numbers(payload, user_text)
    numeric = numeric_violations(spec.texts(out), allowed)
    others = list(spec.extra_check(payload, out))
    bad_phrases = forbidden_phrases(spec.texts(out))
    others += [f"frasa terlarang: {p}" for p in bad_phrases]
    keys = spec.fact_keys(payload)
    for group in spec.ref_groups(out):
        bad = missing_refs(group, keys)
        if bad:
            others.append(f"fact_refs tidak dikenal: {', '.join(bad)}")
    return numeric, others


async def log_event(
    s: AsyncSession,
    bid: UUID,
    task: str,
    provider: AIProvider | None,
    status: str,
    error_code: str | None,
    latency_ms: int,
    tokens: tuple[int, int, int] = (0, 0, 0),
    phash: str | None = None,
    violations: list[str] | None = None,
) -> None:
    await s.execute(
        text(
            "INSERT INTO ai_events (business_id, task, provider, model, prompt_version, status, "
            "error_code, latency_ms, tokens_in, tokens_out, cost_micro_usd, prompt_hash, "
            "violations) VALUES (:bid, :task, :prov, :model, :pv, :st, :err, :lat, :ti, :to, "
            ":cost, :ph, CAST(:viol AS jsonb))"
        ),
        {
            "bid": bid,
            "task": task,
            "prov": provider.name if provider else "none",
            "model": provider.model if provider else "none",
            "pv": PROMPT_VERSIONS[task],
            "st": status,
            "err": error_code,
            "lat": latency_ms,
            "ti": tokens[0],
            "to": tokens[1],
            "cost": tokens[2],
            "ph": phash,
            "viol": json.dumps(violations) if violations else None,
        },
    )


async def generate(
    s: AsyncSession,
    bid: UUID,
    task: str,
    payload: dict[str, Any],
    provider: AIProvider | None,
    cache_key: str | None = None,
    user_text: str = "",
) -> GatewayResult:
    """Jalankan satu tugas AI dengan seluruh guardrail. Tidak pernah melempar karena AI gagal:
    bila ada kegagalan, hasilnya template tetap dengan `fallback_used = True`."""
    spec = TASK_SPECS[task]
    validate_payload(spec.input_schema, payload)  # bug builder = galat server, bukan fallback
    phash = prompt_hash(task, payload)
    started = time_module.monotonic()

    def fallback(reason: str) -> GatewayResult:
        return GatewayResult(spec.template(payload), True, reason, False)

    async def finish(
        res: GatewayResult,
        status: str,
        error: str | None,
        tokens: tuple[int, int, int],
        violations: list[str] | None = None,
    ) -> GatewayResult:
        latency = int((time_module.monotonic() - started) * 1000)
        await log_event(s, bid, task, provider, status, error, latency, tokens, phash, violations)
        return res

    if len(_canonical(payload).encode()) > MAX_INPUT_BYTES:
        code = "AI_INPUT_TOO_LARGE"
        return await finish(fallback(code), "fallback", code, (0, 0, 0))

    if cache_key:
        row = (
            await s.execute(
                text("SELECT response FROM ai_cache WHERE task = :t AND cache_key = :k"),
                {"t": task, "k": cache_key},
            )
        ).first()
        if row is not None:
            out = row.response if isinstance(row.response, dict) else json.loads(row.response)
            return GatewayResult(out, False, None, True)

    if provider is None:
        code = "AI_PROVIDER_UNAVAILABLE"
        return await finish(fallback(code), "fallback", code, (0, 0, 0))

    system = SYSTEM_PROMPTS[task]
    tin = tout = cost = 0
    repair: dict[str, Any] | None = None
    repaired = False
    violations: list[str] = []
    last_error = "AI_VALIDATION_FAILED"
    for _attempt in range(2):  # panggilan awal + satu perbaikan otomatis
        result = None
        for _try in range(2):  # satu pengulangan untuk timeout atau galat penyedia
            try:
                result = await asyncio.wait_for(
                    provider.generate(task, payload, system, repair=repair),
                    timeout=PROVIDER_TIMEOUT_SECONDS,
                )
                break
            except (TimeoutError, ProviderError) as exc:
                last_error = "AI_TIMEOUT" if isinstance(exc, TimeoutError) else "AI_PROVIDER_ERROR"
        if result is None:
            return await finish(fallback(last_error), "fallback", last_error, (tin, tout, cost))
        tin += result.tokens_in
        tout += result.tokens_out
        cost += result.cost_micro_usd
        out = result.output
        problems: list[str] = []
        if isinstance(out, str):
            try:
                out = json.loads(out)
            except ValueError:
                problems.append("keluaran bukan JSON")
        if not problems:
            try:
                validate_payload(spec.output_schema, out)
            except jsonschema.ValidationError as exc:
                problems.append(f"skema: {exc.message}")
                last_error = "AI_SCHEMA_INVALID"
        if not problems:
            numeric, others = semantic_problems(spec, payload, out, user_text)
            violations = numeric
            problems = [f"angka di luar fakta: {n}" for n in numeric] + others
            last_error = "AI_VALIDATION_FAILED"
        if not problems:
            if cache_key:
                await s.execute(
                    text(
                        "INSERT INTO ai_cache (business_id, task, cache_key, response) "
                        "VALUES (:bid, :t, :k, CAST(:r AS jsonb)) "
                        "ON CONFLICT ON CONSTRAINT ai_cache_uq DO NOTHING"
                    ),
                    {"bid": bid, "t": task, "k": cache_key, "r": json.dumps(out)},
                )
            return await finish(
                GatewayResult(out, False, None, False), "ok", None, (tin, tout, cost)
            )
        if repaired:
            break
        repaired = True
        repair = {"errors": problems, "previous": out}
    status_error = "numeric_violation" if violations else last_error
    res = fallback(last_error)
    return await finish(res, "fallback", status_error, (tin, tout, cost), violations or None)
