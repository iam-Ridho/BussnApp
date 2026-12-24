"""Endpoint diagnosis: skor kesiapan, 7 indikator, confidence, break-even, riwayat, gerbang.

Perhitungan dan cache ada di app/services/evaluation.py (hasil per data_version di score_runs).
"""

from datetime import date
from decimal import Decimal
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy import text

from app.core.db import tenant_session
from app.core.deps import get_current_business_id
from app.rule_engine.growth import GATE_SCORE_MIN, evaluate_gate
from app.rule_engine.scoring import score_category
from app.services.evaluation import DiagnosisOut, ensure_evaluation

router = APIRouter(prefix="/diagnosis", tags=["diagnosis"])


class SnapshotOut(BaseModel):
    month: date
    score: int
    category: str
    confidence_level: str
    confidence_k: Decimal
    hari_data: int
    n_ind: int
    delta_prev: int | None
    is_live: bool


class HistoryOut(BaseModel):
    snapshots: list[SnapshotOut]


class GateOut(BaseModel):
    met: bool
    reasons: list[str]
    score: int
    score_min: int
    confidence_level: str


@router.get("", response_model=DiagnosisOut)
async def get_diagnosis(
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> DiagnosisOut:
    return await ensure_evaluation(bid)


@router.get("/gate", response_model=GateOut)
async def get_gate(bid: Annotated[UUID, Depends(get_current_business_id)]) -> GateOut:
    """Gerbang langkah 10 (PRD 2.3): rekomendasi, bukan penghalang."""
    diag = await ensure_evaluation(bid)
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    "SELECT rule_id, severity FROM problems WHERE status IN ('aktif', 'diabaikan')"
                )
            )
        ).all()
    gate = evaluate_gate(diag.score, diag.confidence.level, [(r.rule_id, r.severity) for r in rows])
    return GateOut(
        met=gate.met,
        reasons=list(gate.reasons),
        score=diag.score,
        score_min=GATE_SCORE_MIN,
        confidence_level=diag.confidence.level,
    )


@router.get("/history", response_model=HistoryOut)
async def diagnosis_history(
    bid: Annotated[UUID, Depends(get_current_business_id)],
    months: Annotated[int, Query(ge=1, le=12)] = 12,
) -> HistoryOut:
    """Snapshot bulanan non-sementara (PRD 3.6, E1-04) ditambah bulan berjalan secara langsung.

    Snapshot ditulis oleh pekerjaan terjadwal di Tahap 5; sampai itu ada, riwayat hanya
    berisi bulan berjalan bila skornya bukan sementara. Selisih antarbulan dihitung di sini
    (kode), bukan oleh AI."""
    live = await ensure_evaluation(bid)
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    "SELECT ss.month, r.score, r.confidence_level, r.confidence_k, "
                    "r.hari_data, r.n_ind FROM score_snapshots ss "
                    "JOIN score_runs r ON r.id = ss.score_run_id "
                    "ORDER BY ss.month DESC LIMIT :n"
                ),
                {"n": months},
            )
        ).all()
    items = [
        {
            "month": r.month,
            "score": r.score,
            "confidence_level": r.confidence_level,
            "confidence_k": r.confidence_k,
            "hari_data": r.hari_data,
            "n_ind": r.n_ind,
            "is_live": False,
        }
        for r in rows
    ]
    live_month = live.as_of.replace(day=1)
    if not live.is_provisional and all(i["month"] != live_month for i in items):
        items.insert(
            0,
            {
                "month": live_month,
                "score": live.score,
                "confidence_level": live.confidence.level,
                "confidence_k": live.confidence.k,
                "hari_data": live.hari_data,
                "n_ind": live.n_ind,
                "is_live": True,
            },
        )
        items = items[:months]
    items.sort(key=lambda i: i["month"], reverse=True)
    out: list[SnapshotOut] = []
    for idx, it in enumerate(items):
        prev = items[idx + 1] if idx + 1 < len(items) else None
        out.append(
            SnapshotOut(
                month=it["month"],
                score=it["score"],
                category=score_category(it["score"])[0],
                confidence_level=it["confidence_level"],
                confidence_k=it["confidence_k"],
                hari_data=it["hari_data"],
                n_ind=it["n_ind"],
                delta_prev=(it["score"] - prev["score"]) if prev else None,
                is_live=it["is_live"],
            )
        )
    return HistoryOut(snapshots=out)
