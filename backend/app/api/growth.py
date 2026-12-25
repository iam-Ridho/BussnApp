"""Proyeksi Modal Berentang (PRD 3.10, F-05). Rencana growth oleh AI (F-04) ada di Tahap 5."""

import hashlib
import json
from decimal import Decimal
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import text

from app.ai_gateway import gateway
from app.ai_gateway.facts_builder import build_growth_input
from app.ai_gateway.prompts import PROMPT_VERSIONS
from app.ai_gateway.providers import get_provider
from app.ai_gateway.templates import FALLBACK_LABEL, growth_plan_template
from app.core.config import get_settings
from app.core.copy import DISCLAIMER_RENTANG
from app.core.db import tenant_session
from app.core.deps import get_current_business_id, get_current_user_id
from app.core.errors import AppError
from app.rule_engine.display import months_display, rupiah_display
from app.rule_engine.growth import (
    Assumptions,
    average_monthly_growth,
    evaluate_gate,
    project,
)
from app.rule_engine.money import round_places
from app.services.evaluation import compute_current, ensure_evaluation

router = APIRouter(prefix="/growth", tags=["growth"])

DISCLAIMER = DISCLAIMER_RENTANG
MIN_DAYS_GROWTH = 30


class AssumptionsIn(BaseModel):
    mk_min_bulan: Decimal = Field(default=Decimal(1), ge=0, le=12)
    mk_maks_bulan: Decimal = Field(default=Decimal(2), ge=0, le=12)
    cadangan: Decimal = Field(default=Decimal("0.10"), ge=0, le=1)
    u_rendah: Decimal | None = Field(default=None, ge=0, le=1)
    u_tinggi: Decimal | None = Field(default=None, ge=0, le=1)

    @model_validator(mode="after")
    def _urutan(self) -> "AssumptionsIn":
        if self.mk_min_bulan > self.mk_maks_bulan:
            raise ValueError("mk_min_bulan tidak boleh lebih besar dari mk_maks_bulan")
        if (
            self.u_rendah is not None
            and self.u_tinggi is not None
            and self.u_rendah > self.u_tinggi
        ):
            raise ValueError("u_rendah tidak boleh lebih besar dari u_tinggi")
        return self


class ProjectionIn(BaseModel):
    goal: Literal["tambah_alat", "buka_cabang", "tambah_stok"]
    investasi_min: int = Field(gt=0)
    investasi_maks: int = Field(gt=0)
    assumptions: AssumptionsIn | None = None

    @model_validator(mode="after")
    def _kisaran(self) -> "ProjectionIn":
        if self.investasi_maks < self.investasi_min:
            raise ValueError("investasi_maks tidak boleh lebih kecil dari investasi_min")
        return self


class MoneyRange(BaseModel):
    min: int
    maks: int
    display: str


class GateBrief(BaseModel):
    met: bool
    reasons: list[str]


class ProjectionOut(BaseModel):
    goal: str
    modal_kerja: MoneyRange
    kebutuhan_min: int
    kebutuhan_maks: int
    kebutuhan_display: str
    payback_min: Decimal | None
    payback_maks: Decimal | None
    payback_display: str
    payback_note: str | None
    warnings: list[str]
    assumptions: list[dict[str, Any]]
    gate: GateBrief
    hari_data: int
    min_data_met: bool
    disclaimer: str


async def _compute(bid: UUID, body: ProjectionIn) -> tuple[ProjectionOut, Any, Any, Any]:
    evaluated = await ensure_evaluation(bid)  # menyegarkan masalah untuk gerbang
    async with tenant_session(bid) as s:
        data, diag = await compute_current(s, bid)
        rows = (
            await s.execute(
                text(
                    "SELECT rule_id, severity FROM problems WHERE status IN ('aktif', 'diabaikan')"
                )
            )
        ).all()
    a = body.assumptions
    assumptions = (
        Assumptions(
            mk_min_bulan=a.mk_min_bulan,
            mk_maks_bulan=a.mk_maks_bulan,
            cadangan=a.cadangan,
            u_rendah=a.u_rendah,
            u_tinggi=a.u_tinggi,
        )
        if a
        else None
    )
    g_m = average_monthly_growth(data.ledger, data.as_of)
    proj = project(body.goal, body.investasi_min, body.investasi_maks, diag, g_m, assumptions)
    gate = evaluate_gate(
        evaluated.score, evaluated.confidence.level, [(r.rule_id, r.severity) for r in rows]
    )
    pb_min = round_places(proj.payback_min, 1) if proj.payback_min is not None else None
    pb_maks = round_places(proj.payback_maks, 1) if proj.payback_maks is not None else None
    payback_display = (
        f"{months_display(pb_min)} sampai {months_display(pb_maks)}"
        if pb_min is not None and pb_maks is not None
        else (proj.payback_note or "tidak dapat dihitung")
    )
    out = ProjectionOut(
        goal=proj.goal,
        modal_kerja=MoneyRange(
            min=proj.mk_min,
            maks=proj.mk_maks,
            display=f"{rupiah_display(proj.mk_min)} sampai {rupiah_display(proj.mk_maks)}",
        ),
        kebutuhan_min=proj.kebutuhan_min,
        kebutuhan_maks=proj.kebutuhan_maks,
        kebutuhan_display=(
            f"{rupiah_display(proj.kebutuhan_min)} sampai {rupiah_display(proj.kebutuhan_maks)}"
        ),
        payback_min=pb_min,
        payback_maks=pb_maks,
        payback_display=payback_display,
        payback_note=proj.payback_note,
        warnings=list(proj.warnings),
        assumptions=list(proj.assumptions),
        gate=GateBrief(met=gate.met, reasons=list(gate.reasons)),
        hari_data=diag.hari_data,
        min_data_met=diag.hari_data >= MIN_DAYS_GROWTH,
        disclaimer=DISCLAIMER,
    )
    return out, proj, gate, evaluated


@router.post("/projection", response_model=ProjectionOut)
async def growth_projection(
    body: ProjectionIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
) -> ProjectionOut:
    out, _proj, _gate, _diag = await _compute(bid, body)
    return out


class PlanStageOut(BaseModel):
    tahap: int
    minggu: str
    tujuan: str
    aktivitas: list[str]
    indikator_keberhasilan: str
    fact_refs: list[str]


class PlanOut(BaseModel):
    plan_id: UUID
    ringkasan: str
    stages: list[PlanStageOut]
    caveat: str
    banner: str | None
    projection: ProjectionOut
    fallback_used: bool
    fallback_reason: str | None
    label: str | None
    cached: bool


@router.post("/plan", response_model=PlanOut)
async def growth_plan(
    body: ProjectionIn,
    bid: Annotated[UUID, Depends(get_current_business_id)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> PlanOut:
    """Rencana tumbuh bertahap (F-04). Angka dari Proyeksi Modal; AI hanya menyusun narasinya.
    Butuh minimal 30 hari data. Gerbang belum terpenuhi tetap boleh, dengan banner peringatan."""
    projection, proj, gate, diag = await _compute(bid, body)
    if not projection.min_data_met:
        raise AppError(
            422,
            "GROWTH_DATA_INSUFFICIENT",
            f"Rencana tumbuh butuh minimal {MIN_DAYS_GROWTH} hari data "
            f"(baru {projection.hari_data}).",
        )
    payload = build_growth_input(body.goal, gate.met, proj)
    settings = get_settings()
    reason: str | None = None
    cached = False
    if not await gateway.has_ai_consent(user_id):
        output, reason = growth_plan_template(payload), "AI_CONSENT_REQUIRED"
    else:
        key = hashlib.sha256(
            json.dumps(
                [
                    diag.data_version,
                    PROMPT_VERSIONS["growth_plan"],
                    settings.ai_provider,
                    payload["goal"],
                    payload["computed"],
                ],
                sort_keys=True,
                default=str,
            ).encode()
        ).hexdigest()
        async with tenant_session(bid) as s:
            result = await gateway.generate(
                s, bid, "growth_plan", payload, get_provider(settings.ai_provider), key
            )
        output, reason, cached = result.output, result.fallback_reason, result.cached
    async with tenant_session(bid) as s:
        plan_id = (
            await s.execute(
                text(
                    "INSERT INTO growth_plans (business_id, goal, investasi_min, investasi_maks, "
                    "assumptions, projection, plan, data_version) VALUES (:b, :g, :imin, :imax, "
                    "CAST(:a AS jsonb), CAST(:pr AS jsonb), CAST(:pl AS jsonb), :dv) RETURNING id"
                ),
                {
                    "b": bid,
                    "g": body.goal,
                    "imin": body.investasi_min,
                    "imax": body.investasi_maks,
                    "a": json.dumps(projection.assumptions),
                    "pr": projection.model_dump_json(),
                    "pl": json.dumps(output),
                    "dv": diag.data_version,
                },
            )
        ).scalar_one()
    banner = None
    if not gate.met:
        banner = "Belum disarankan dijalankan sekarang. " + " ".join(gate.reasons)
    return PlanOut(
        plan_id=plan_id,
        ringkasan=output["ringkasan"],
        stages=[PlanStageOut(**s) for s in output["stages"]],
        caveat=output["caveat"],
        banner=banner,
        projection=projection,
        fallback_used=reason is not None,
        fallback_reason=reason,
        label=FALLBACK_LABEL if reason else None,
        cached=cached,
    )
