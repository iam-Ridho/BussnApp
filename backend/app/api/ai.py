"""Endpoint AI: analisis naratif (PRD F-01, 5.3). Konsultasi dan Growth Plan ada di Tahap 5."""

import hashlib
import json
from datetime import date, datetime, timedelta
from typing import Annotated, Any
from uuid import UUID, uuid4
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, Field, field_validator, model_validator
from sqlalchemy import text

from app.ai_gateway import gateway
from app.ai_gateway.facts_builder import (
    ProblemFact,
    build_consult_input,
    build_narrative_input,
    build_period_facts,
)
from app.ai_gateway.prompts import PROMPT_VERSIONS
from app.ai_gateway.providers import get_provider
from app.ai_gateway.redaction import redact_pii
from app.ai_gateway.scope import check_scope
from app.ai_gateway.templates import FALLBACK_LABEL, narrative_template
from app.core.config import get_settings
from app.core.crypto import decrypt_text, encrypt_text
from app.core.db import tenant_session
from app.core.deps import get_current_business_id, get_current_user_id
from app.core.errors import AppError
from app.rule_engine import reports
from app.rule_engine.windows import Ledger
from app.services.evaluation import as_json, ensure_evaluation
from app.services.rule_data import business_today, load_engine_input

router = APIRouter(prefix="/ai", tags=["ai"])

MAX_PERIOD_DAYS = 366


class PeriodIn(BaseModel):
    start: date
    end: date

    @model_validator(mode="after")
    def _urutan(self) -> "PeriodIn":
        if self.start > self.end:
            raise ValueError("start tidak boleh setelah end")
        if (self.end - self.start).days + 1 > MAX_PERIOD_DAYS:
            raise ValueError("periode maksimal 366 hari")
        return self


class NarrativeIn(BaseModel):
    period: PeriodIn


class HighlightOut(BaseModel):
    text: str
    fact_refs: list[str]


class NarrativeOut(BaseModel):
    narrative: str
    highlights: list[HighlightOut]
    caveat: str
    fallback_used: bool
    fallback_reason: str | None
    label: str | None
    cached: bool


def _problem_facts(rows: list[Any]) -> list[ProblemFact]:
    out = []
    for r in rows:
        facts = as_json(r.facts)
        values = facts.get("values", {})
        out.append(
            ProblemFact(
                rule_id=r.rule_id,
                title=facts.get("title", r.rule_id),
                severity=r.severity,
                pemicu=str(values.get("pemicu", "")),
                trigger_value=r.trigger_value,
                dampak_rp=facts.get("dampak_rp"),
                rank=r.rank,
                target_weeks=facts.get("target_weeks"),
                problem_id=str(r.id),
            )
        )
    return out


def _period_ledger_facts(ledger: Ledger, start: date, end: date) -> tuple[Any, Any | None]:
    current = reports.profit_loss(ledger.totals(start, end))
    length = (end - start).days + 1
    prev_end = start - timedelta(days=1)
    prev_start = prev_end - timedelta(days=length - 1)
    prev_totals = ledger.totals(prev_start, prev_end)
    prev = reports.profit_loss(prev_totals) if prev_totals.hari_data > 0 else None
    return current, prev


@router.post("/narrative", response_model=NarrativeOut)
async def narrative(
    body: NarrativeIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> NarrativeOut:
    """Narasi <= 120 kata dari angka Rule Engine. Tanpa persetujuan AI, atau bila AI gagal
    validasi, yang tampil adalah template tetap berlabel 'penjelasan otomatis sederhana'."""
    start, end = body.period.start, body.period.end
    diag = await ensure_evaluation(bid)
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid, as_of=end)
        rows = (
            await s.execute(
                text(
                    "SELECT id, rule_id, severity, rank, trigger_value, facts FROM problems "
                    "WHERE status = 'aktif' ORDER BY rank LIMIT 3"
                )
            )
        ).all()
    pl, prev_pl = _period_ledger_facts(data.ledger, start, end)
    cash = reports.cash_flow(data.ledger, start, end, data.profile.opening_cash)
    period_days = data.ledger.hari_data(start, end)
    payload = build_narrative_input(
        str(uuid4()),
        start,
        end,
        pl,
        prev_pl,
        cash,
        diag.score,
        diag.confidence.level,
        diag.hari_data,
        diag.confidence.label,
        _problem_facts(list(rows)),
    )

    def as_out(output: dict[str, Any], reason: str | None, cached: bool = False) -> NarrativeOut:
        return NarrativeOut(
            narrative=output["narrative"],
            highlights=[HighlightOut(**h) for h in output["highlights"]],
            caveat=output["caveat"],
            fallback_used=reason is not None,
            fallback_reason=reason,
            label=FALLBACK_LABEL if reason is not None else None,
            cached=cached,
        )

    if period_days == 0:
        return as_out(narrative_template(payload), "NO_DATA")
    if not await gateway.has_ai_consent(user_id):
        return as_out(narrative_template(payload), "AI_CONSENT_REQUIRED")

    settings = get_settings()
    # G8: cache per (usaha, periode, versi data, versi prompt)
    key_src = "|".join(
        [
            str(start),
            str(end),
            str(diag.data_version),
            PROMPT_VERSIONS["narrative"],
            settings.ai_provider,
        ]
    )
    cache_key = hashlib.sha256(key_src.encode()).hexdigest()
    async with tenant_session(bid) as s:
        result = await gateway.generate(
            s, bid, "narrative", payload, get_provider(settings.ai_provider), cache_key
        )
    if result.fallback_used and result.fallback_reason is None:
        raise AppError(500, "AI_INTERNAL", "Gateway AI tidak konsisten.")
    return as_out(result.output, result.fallback_reason, result.cached)


# --------------------------------------------------------------------------- konsultasi (Tugas 4)

HISTORY_TURNS = 6
HISTORY_PAGE = 20


class ConsultIn(BaseModel):
    question: str = Field(min_length=1, max_length=500)

    @field_validator("question")
    @classmethod
    def _not_blank(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("pertanyaan tidak boleh kosong")
        return v


class ConsultOut(BaseModel):
    message_id: UUID
    scope: str
    answer: str
    fact_refs: list[str]
    refusal_reason: str | None
    fallback_used: bool
    remaining_today: int


class ChatMessageOut(BaseModel):
    id: UUID
    role: str
    content: str
    scope: str | None
    fact_refs: list[str]
    created_at: datetime


class ChatHistoryOut(BaseModel):
    messages: list[ChatMessageOut]
    next_before: datetime | None


async def _save_message(
    s: Any,
    bid: UUID,
    role: str,
    content: str,
    scope: str | None = None,
    refs: list[str] | None = None,
) -> tuple[UUID, datetime]:
    row = (
        await s.execute(
            text(
                "INSERT INTO chat_messages "
                "(business_id, role, content, scope, fact_refs, created_at) "
                "VALUES (:b, :r, :c, :sc, CAST(:fr AS jsonb), clock_timestamp()) "
                "RETURNING id, created_at"
            ),
            {
                "b": bid,
                "r": role,
                "c": encrypt_text(content, bid),
                "sc": scope,
                "fr": json.dumps(refs or []),
            },
        )
    ).one()
    return row.id, row.created_at


@router.post("/consult", response_model=ConsultOut)
async def consult(
    body: ConsultIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> ConsultOut:
    """Tanya jawab berbasis ringkasan angka (bukan data mentah). Batas 30 pesan per hari."""
    await gateway.ensure_ai_consent(user_id)  # tanpa persetujuan, fitur chat tidak tersedia
    diag = await ensure_evaluation(bid)
    async with tenant_session(bid) as s:
        tz = (await s.execute(text("SELECT timezone FROM businesses"))).scalar_one()
        await gateway.check_daily_limit(s, "consult", tz)
        used = (
            await s.execute(
                text(
                    "SELECT count(*) FROM ai_events WHERE task = 'consult' AND created_at >= :since"
                ),
                {
                    "since": datetime.combine(
                        business_today(tz), datetime.min.time(), tzinfo=ZoneInfo(tz)
                    )
                },
            )
        ).scalar_one()
        rows = (
            await s.execute(
                text(
                    "SELECT role, content FROM chat_messages ORDER BY created_at DESC, id LIMIT :n"
                ),
                {"n": HISTORY_TURNS},
            )
        ).all()
    history = [{"role": r.role, "content": decrypt_text(r.content, bid)} for r in reversed(rows)]

    decision = check_scope(body.question)
    if not decision.in_scope:
        async with tenant_session(bid) as s:
            await gateway.log_event(s, bid, "consult", None, "ok", "scope_refused", 0)
            await _save_message(s, bid, "user", body.question)
            mid, _ts = await _save_message(
                s, bid, "assistant", decision.message or "", "out_of_scope", []
            )
        return ConsultOut(
            message_id=mid,
            scope="out_of_scope",
            answer=decision.message or "",
            fact_refs=[],
            refusal_reason=decision.code,
            fallback_used=False,
            remaining_today=max(0, gateway.CHAT_DAILY_LIMIT - used - 1),
        )

    settings = get_settings()
    today = business_today(tz)
    start = today.replace(day=1)
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid, as_of=today)
        prob_rows = (
            await s.execute(
                text(
                    "SELECT id, rule_id, severity, rank, trigger_value, facts FROM problems "
                    "WHERE status = 'aktif' ORDER BY rank LIMIT 3"
                )
            )
        ).all()
    pl, prev_pl = _period_ledger_facts(data.ledger, start, today)
    cash = reports.cash_flow(data.ledger, start, today, data.profile.opening_cash)
    # Hanya salinan tersamarkan yang dikirim ke AI; teks asli tetap di riwayat terenkripsi
    safe_history = [{**h, "content": redact_pii(h["content"])} for h in history]
    payload = build_consult_input(
        redact_pii(body.question),
        safe_history,
        start,
        today,
        diag.score,
        diag.category,
        diag.confidence.level,
        diag.hari_data,
        diag.confidence.label,
        build_period_facts(pl, prev_pl, cash, diag.score),
        _problem_facts(list(prob_rows)),
    )
    user_text = " ".join(
        [redact_pii(body.question), *[h["content"] for h in safe_history if h["role"] == "user"]]
    )
    async with tenant_session(bid) as s:
        result = await gateway.generate(
            s, bid, "consult", payload, get_provider(settings.ai_provider), None, user_text
        )
        out = result.output
        answer_text = (out["answer"] or "").strip() or (out["refusal_reason"] or "").strip()
        await _save_message(s, bid, "user", body.question)
        mid, _ts = await _save_message(
            s, bid, "assistant", answer_text, out["scope"], out["fact_refs"]
        )
    return ConsultOut(
        message_id=mid,
        scope=out["scope"],
        answer=answer_text,
        fact_refs=out["fact_refs"],
        refusal_reason=out["refusal_reason"],
        fallback_used=result.fallback_used,
        remaining_today=max(0, gateway.CHAT_DAILY_LIMIT - used - 1),
    )


@router.get("/consult/history", response_model=ChatHistoryOut)
async def consult_history(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    before: datetime | None = None,
    limit: Annotated[int, Query(ge=1, le=50)] = HISTORY_PAGE,
) -> ChatHistoryOut:
    """Riwayat terbaru lebih dulu; `next_before` untuk halaman berikutnya (isi didekripsi)."""
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    "SELECT id, role, content, scope, fact_refs, created_at FROM chat_messages "
                    "WHERE (CAST(:before AS timestamptz) IS NULL OR created_at < :before) "
                    "ORDER BY created_at DESC, id LIMIT :n"
                ),
                {"before": before, "n": limit + 1},
            )
        ).all()
    page = rows[:limit]
    return ChatHistoryOut(
        messages=[
            ChatMessageOut(
                id=r.id,
                role=r.role,
                content=decrypt_text(r.content, bid),
                scope=r.scope,
                fact_refs=list(as_json(r.fact_refs)),
                created_at=r.created_at,
            )
            for r in page
        ],
        next_before=page[-1].created_at if len(rows) > limit else None,
    )


@router.delete("/consult/history", status_code=204)
async def clear_consult_history(
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> None:
    """Hapus seluruh riwayat chat konsultasi AI milik usaha saat ini."""
    async with tenant_session(bid) as s:
        await s.execute(text("DELETE FROM chat_messages"))
