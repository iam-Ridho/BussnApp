"""Action Plan dan kartu aksi (PRD F-03, Tugas 3).

Peringkat dan target tanggal dari kode (Rule Engine); AI hanya menulis judul, langkah, dan alasan.
Kartu dibuat sekali per masalah. Setelah masalah selesai, kartunya ditandai terverifikasi data.
"""

import hashlib
import json
from datetime import date, timedelta
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy import text

from app.ai_gateway import gateway
from app.ai_gateway.facts_builder import ProblemFact, build_action_plan_input
from app.ai_gateway.prompts import PROMPT_VERSIONS
from app.ai_gateway.providers import get_provider
from app.ai_gateway.templates import FALLBACK_LABEL, action_plan_template
from app.core.config import get_settings
from app.core.db import tenant_session
from app.core.deps import get_current_business_id, get_current_user_id
from app.core.errors import AppError
from app.rule_engine.problems import TARGET_WEEKS
from app.services.evaluation import as_json, ensure_evaluation
from app.services.rule_data import business_today

router = APIRouter(tags=["action-plan"])

CARD_STATUSES = ("belum_mulai", "dikerjakan", "selesai", "dilewati")
MAX_CARDS = 5

CARD_SQL = (
    "SELECT c.id, c.problem_id, c.title, c.steps, c.why, c.rank, c.target_date, c.status, "
    "c.verified_by_data, c.created_at, p.rule_id, p.severity, p.status AS problem_status, "
    "p.rank AS problem_rank FROM action_cards c JOIN problems p ON p.id = c.problem_id"
)


class CardOut(BaseModel):
    id: UUID
    problem_id: UUID
    rule_id: str
    severity: str
    problem_status: str
    title: str
    steps: list[str]
    why: str
    rank: int
    target_date: date | None
    status: str
    verified_by_data: bool


class CardListOut(BaseModel):
    cards: list[CardOut]


class GenerateOut(BaseModel):
    cards: list[CardOut]
    generated: int
    fallback_used: bool
    fallback_reason: str | None
    label: str | None


class CardPatchIn(BaseModel):
    status: Literal["belum_mulai", "dikerjakan", "selesai", "dilewati"] | None = None
    target_date: date | None = None


def _card(r: Any) -> CardOut:
    rank = r.problem_rank if r.problem_status == "aktif" and r.problem_rank else r.rank
    return CardOut(
        id=r.id,
        problem_id=r.problem_id,
        rule_id=r.rule_id,
        severity=r.severity,
        problem_status=r.problem_status,
        title=r.title,
        steps=list(as_json(r.steps)),
        why=r.why,
        rank=rank,
        target_date=r.target_date,
        status=r.status,
        verified_by_data=r.verified_by_data,
    )


async def _mark_verified(s: Any) -> None:
    """Masalah selesai berdasarkan data -> kartunya terverifikasi (PRD F-03)."""
    await s.execute(
        text(
            "UPDATE action_cards SET verified_by_data = true WHERE NOT verified_by_data "
            "AND problem_id IN (SELECT id FROM problems WHERE status = 'selesai')"
        )
    )


async def _list(s: Any, status: str | None) -> list[CardOut]:
    where = " WHERE c.status = :st" if status else ""
    rows = (
        await s.execute(
            text(
                f"{CARD_SQL}{where} ORDER BY (p.status = 'aktif') DESC, "
                "p.rank NULLS LAST, c.created_at DESC LIMIT 20"
            ),
            {"st": status} if status else {},
        )
    ).all()
    return [_card(r) for r in rows]


@router.get("/action-cards", response_model=CardListOut)
async def list_cards(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    status: Annotated[
        Literal["belum_mulai", "dikerjakan", "selesai", "dilewati"] | None, Query()
    ] = None,
) -> CardListOut:
    await ensure_evaluation(bid)  # menyelaraskan status masalah sebelum membaca kartu
    async with tenant_session(bid) as s:
        await _mark_verified(s)
        return CardListOut(cards=await _list(s, status))


@router.patch("/action-cards/{card_id}", response_model=CardOut)
async def patch_card(
    card_id: UUID,
    body: CardPatchIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> CardOut:
    if body.status is None and body.target_date is None:
        raise AppError(422, "VALIDATION_ERROR", "Tidak ada perubahan.", {"status": "wajib diisi"})
    async with tenant_session(bid) as s:
        sets, params = [], {"id": card_id}
        if body.status is not None:
            sets.append("status = :st")
            params["st"] = body.status
        if body.target_date is not None:
            sets.append("target_date = :td")
            params["td"] = body.target_date
        res = await s.execute(
            text(f"UPDATE action_cards SET {', '.join(sets)} WHERE id = :id RETURNING id"), params
        )
        if res.first() is None:
            raise AppError(404, "CARD_NOT_FOUND", "Kartu aksi tidak ditemukan.")
        await _mark_verified(s)
        row = (await s.execute(text(f"{CARD_SQL} WHERE c.id = :id"), {"id": card_id})).one()
    return _card(row)


@router.post("/action-plan/generate", response_model=GenerateOut)
async def generate_action_plan(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> GenerateOut:
    """Buat kartu untuk maksimal 5 masalah aktif teratas yang belum punya kartu."""
    diag = await ensure_evaluation(bid)
    settings = get_settings()
    async with tenant_session(bid) as s:
        tz = (await s.execute(text("SELECT timezone FROM businesses"))).scalar_one()
        today = business_today(tz)
        await _mark_verified(s)
        problems = (
            await s.execute(
                text(
                    "SELECT id, rule_id, severity, rank, trigger_value, facts FROM problems "
                    "WHERE status = 'aktif' AND rank <= :n ORDER BY rank"
                ),
                {"n": MAX_CARDS},
            )
        ).all()
        have = {
            r.problem_id
            for r in (await s.execute(text("SELECT problem_id FROM action_cards"))).all()
        }
        # peringkat terbaru ikut diperbarui pada kartu yang sudah ada
        for p in problems:
            await s.execute(
                text("UPDATE action_cards SET rank = :r WHERE problem_id = :p AND rank <> :r"),
                {"r": p.rank, "p": p.id},
            )
    missing = [p for p in problems if p.id not in have]
    reason: str | None = None
    generated = 0
    if missing:
        facts_list = []
        for p in missing:
            f = as_json(p.facts)
            values = f.get("values", {})
            facts_list.append(
                ProblemFact(
                    rule_id=p.rule_id,
                    title=f.get("title", p.rule_id),
                    severity=p.severity,
                    pemicu=str(values.get("pemicu", "")),
                    trigger_value=p.trigger_value,
                    dampak_rp=f.get("dampak_rp"),
                    rank=p.rank,
                    target_weeks=TARGET_WEEKS[p.rank],
                    problem_id=str(p.id),
                )
            )
        payload = build_action_plan_input(facts_list)
        if not await gateway.has_ai_consent(user_id):
            output, reason = action_plan_template(payload), "AI_CONSENT_REQUIRED"
        else:
            key_src = "|".join(
                [str(diag.data_version), PROMPT_VERSIONS["action_plan"], settings.ai_provider]
                + [f"{p.problem_id}:{p.rank}" for p in facts_list]
            )
            async with tenant_session(bid) as s:
                result = await gateway.generate(
                    s,
                    bid,
                    "action_plan",
                    payload,
                    get_provider(settings.ai_provider),
                    hashlib.sha256(key_src.encode()).hexdigest(),
                )
            output, reason = result.output, result.fallback_reason
        by_problem = {c["problem_id"]: c for c in output["cards"]}
        async with tenant_session(bid) as s:
            for p in missing:
                card = by_problem.get(str(p.id))
                if card is None:  # AI tidak menulis kartu ini: pakai template untuk masalah itu
                    card = action_plan_template(
                        {
                            **payload,
                            "problems": [
                                x for x in payload["problems"] if x["problem_id"] == str(p.id)
                            ],
                        }
                    )["cards"][0]
                await s.execute(
                    text(
                        "INSERT INTO action_cards (business_id, problem_id, title, steps, why, "
                        "rank, target_date) VALUES (:b, :p, :t, CAST(:st AS jsonb), :w, :r, :td) "
                        "ON CONFLICT (problem_id) DO NOTHING"
                    ),
                    {
                        "b": bid,
                        "p": p.id,
                        "t": card["title"],
                        "st": json.dumps(card["steps"]),
                        "w": card["why"],
                        "r": p.rank,
                        "td": today + timedelta(weeks=TARGET_WEEKS[p.rank]),
                    },
                )
                generated += 1
    async with tenant_session(bid) as s:
        cards = [c for c in await _list(s, None) if c.problem_status == "aktif"][:MAX_CARDS]
    return GenerateOut(
        cards=cards,
        generated=generated,
        fallback_used=reason is not None,
        fallback_reason=reason,
        label=FALLBACK_LABEL if reason else None,
    )
