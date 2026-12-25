"""Masalah terdeteksi dan prioritas (PRD 3.8, E3-01, E3-03)."""

from datetime import date, datetime, timedelta
from decimal import Decimal
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy import text

from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.core.errors import AppError
from app.rule_engine.problems import TARGET_WEEKS
from app.services.evaluation import SNOOZE_DAYS, as_json, ensure_evaluation
from app.services.ledger import bump_data_version
from app.services.rule_data import business_today

router = APIRouter(prefix="/problems", tags=["problems"])

COLUMNS = (
    "id, rule_id, severity, dampak, kemudahan, priority, rank, trigger_value, facts, status, "
    "first_seen_at, resolved_at, snoozed_until"
)


class ProblemOut(BaseModel):
    id: UUID
    rule_id: str
    title: str
    summary: str
    severity: str
    dampak: int
    kemudahan: int
    priority: int
    rank: int | None
    target_weeks: int | None
    trigger_value: Decimal | None
    dampak_rp: int | None
    facts: dict[str, Any]
    status: str
    first_seen_at: datetime
    resolved_at: datetime | None
    snoozed_until: date | None


class ProblemListOut(BaseModel):
    items: list[ProblemOut]
    confidence_label: str
    message: str | None


class ProblemPatchIn(BaseModel):
    status: Literal["diabaikan"]


def _out(r: Any) -> ProblemOut:
    facts = as_json(r.facts)
    return ProblemOut(
        id=r.id,
        rule_id=r.rule_id,
        title=facts.get("title", r.rule_id),
        summary=facts.get("summary", ""),
        severity=r.severity,
        dampak=r.dampak,
        kemudahan=r.kemudahan,
        priority=r.priority,
        rank=r.rank,
        target_weeks=TARGET_WEEKS.get(r.rank) if r.rank is not None else None,
        trigger_value=r.trigger_value,
        dampak_rp=facts.get("dampak_rp"),
        facts=facts.get("values", {}),
        status=r.status,
        first_seen_at=r.first_seen_at,
        resolved_at=r.resolved_at,
        snoozed_until=r.snoozed_until,
    )


@router.get("", response_model=ProblemListOut)
async def list_problems(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    status: Annotated[Literal["aktif", "selesai", "diabaikan"], Query()] = "aktif",
) -> ProblemListOut:
    diag = await ensure_evaluation(bid)
    order = (
        "rank ASC NULLS LAST, priority DESC, rule_id"
        if status == "aktif"
        else "coalesce(resolved_at, first_seen_at) DESC, rule_id"
    )
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(f"SELECT {COLUMNS} FROM problems WHERE status = :st ORDER BY {order}"),
                {"st": status},
            )
        ).all()
    items = [_out(r) for r in rows]
    message = None
    if status == "aktif" and not items:
        message = "Belum ada masalah terdeteksi."
    return ProblemListOut(items=items, confidence_label=diag.confidence.label, message=message)


@router.patch("/{problem_id}", response_model=ProblemOut)
async def patch_problem(
    problem_id: UUID,
    body: ProblemPatchIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ProblemOut:
    """Sembunyikan masalah selama 30 hari. Masalah tetap dihitung 'terbuka' oleh gerbang."""
    async with tenant_session(bid) as s:
        tz = (await s.execute(text("SELECT timezone FROM businesses"))).scalar_one_or_none()
        until = business_today(tz) + timedelta(days=SNOOZE_DAYS)
        row = (
            await s.execute(
                text(f"SELECT {COLUMNS} FROM problems WHERE id = :id"), {"id": problem_id}
            )
        ).first()
        if row is None:
            raise AppError(404, "PROBLEM_NOT_FOUND", "Masalah tidak ditemukan.")
        if row.status != "aktif":
            raise AppError(409, "PROBLEM_NOT_ACTIVE", "Hanya masalah aktif yang dapat diabaikan.")
        updated = (
            await s.execute(
                text(
                    f"UPDATE problems SET status = 'diabaikan', snoozed_until = :u, rank = NULL "
                    f"WHERE id = :id RETURNING {COLUMNS}"
                ),
                {"id": problem_id, "u": until},
            )
        ).one()
        # Peringkat masalah lain berubah, jadi hasil evaluasi lama tidak boleh dipakai lagi
        await bump_data_version(s, bid)
    return _out(updated)
