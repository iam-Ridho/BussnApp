"""Evaluasi Rule Engine lengkap per versi data (Tahap 3 dan 4).

`ensure_evaluation` menghitung diagnosis, anomali A01, dan masalah R01-R11 sekali per
(data_version, tanggal acuan, versi konfigurasi), menyimpan hasilnya (score_runs, anomalies,
problems), lalu melayani panggilan berikutnya dari tabel itu. Penulisan data apa pun menaikkan
`data_version`, jadi hasil basi tidak pernah dipakai.
"""

import json
from datetime import date, timedelta
from decimal import Decimal
from typing import Any
from uuid import UUID

from pydantic import BaseModel
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.copy import DISCLAIMER_SKOR
from app.core.db import tenant_session
from app.rule_engine.anomalies import Anomaly, evaluate_a01
from app.rule_engine.hpp import RecipeLineInput, compute_product_margin
from app.rule_engine.money import round_places, round_score
from app.rule_engine.problems import (
    DEFAULT_KEMUDAHAN,
    Problem,
    ProductWindow,
    evaluate_problems,
)
from app.rule_engine.scoring import Diagnosis, diagnose, jsonable, score_category
from app.services.rule_data import EngineInput, load_engine_input

RESOLVE_AFTER_DAYS = 7
SNOOZE_DAYS = 30


# ----------------------------------------------------------------------------- respons diagnosis


class ConfidenceOut(BaseModel):
    k: Decimal
    level: str
    label: str
    reason: str


class IndicatorOut(BaseModel):
    code: str
    name: str
    weight: Decimal
    available: bool
    score: int | None
    color: str | None
    missing_requirement: str | None
    inputs: dict[str, Any]


class BreakevenOut(BaseModel):
    dapat_dihitung: bool
    keterangan: str | None
    biaya_tetap_bulanan: int
    cmr: Decimal | None
    bep_harian: int | None
    bep_unit: int | None
    omzet_rata_harian: int
    rasio_aman: Decimal | None
    peringatan: bool


class DiagnosisOut(BaseModel):
    disclaimer: str = DISCLAIMER_SKOR  # default agar baris score_runs lama tetap valid
    as_of: date
    data_version: int
    score: int
    category: str
    color: str
    is_provisional: bool
    n_ind: int
    hari_data: int
    diagnosis_awal: bool
    confidence: ConfidenceOut
    indicators: list[IndicatorOut]
    breakeven: BreakevenOut | None


def as_json(value: Any) -> Any:
    """Kolom jsonb dari query text() bisa berupa str atau objek, tergantung driver."""
    return json.loads(value) if isinstance(value, str) else value


def build_response(diag: Diagnosis, data_version: int) -> DiagnosisOut:
    indicators = []
    for i in diag.indicators:
        sc = round_score(i.score) if i.score is not None else None
        indicators.append(
            IndicatorOut(
                code=i.code,
                name=i.name,
                weight=i.weight,
                available=i.available,
                score=sc,
                color=score_category(sc)[1] if sc is not None else None,
                missing_requirement=i.missing_requirement,
                inputs=jsonable(i.inputs),
            )
        )
    be = diag.breakeven
    return DiagnosisOut(
        as_of=diag.as_of,
        data_version=data_version,
        score=diag.score,
        category=diag.category,
        color=diag.color,
        is_provisional=diag.is_provisional,
        n_ind=diag.n_ind,
        hari_data=diag.hari_data,
        diagnosis_awal=diag.diagnosis_awal,
        confidence=ConfidenceOut(
            k=diag.confidence.k,
            level=diag.confidence.level,
            label=diag.confidence.label,
            reason=diag.confidence.reason,
        ),
        indicators=indicators,
        breakeven=(
            BreakevenOut(
                dapat_dihitung=be.dapat_dihitung,
                keterangan=be.keterangan,
                biaya_tetap_bulanan=be.biaya_tetap_bulanan,
                cmr=round_places(be.cmr, 4) if be.cmr is not None else None,
                bep_harian=be.bep_harian,
                bep_unit=be.bep_unit,
                omzet_rata_harian=be.omzet_rata_harian,
                rasio_aman=round_places(be.rasio_aman, 4) if be.rasio_aman is not None else None,
                peringatan=be.peringatan,
            )
            if be is not None
            else None
        ),
    )


# ----------------------------------------------------------------------------- konfigurasi aturan


async def load_rule_config(
    s: AsyncSession,
) -> tuple[dict[str, dict[str, Decimal]], dict[str, int], dict[str, bool]]:
    rows = (
        await s.execute(text("SELECT rule_id, params, kemudahan, enabled FROM rule_config"))
    ).all()
    params: dict[str, dict[str, Decimal]] = {}
    kemudahan = dict(DEFAULT_KEMUDAHAN)
    enabled: dict[str, bool] = {}
    for r in rows:
        params[r.rule_id] = {k: Decimal(str(v)) for k, v in as_json(r.params).items()}
        if r.kemudahan is not None:
            kemudahan[r.rule_id] = int(r.kemudahan)
        enabled[r.rule_id] = bool(r.enabled)
    return params, kemudahan, enabled


async def load_product_windows(
    s: AsyncSession, as_of: date, hari_w30: int
) -> tuple[ProductWindow, ...]:
    if hari_w30 <= 0:
        return ()
    start = as_of - timedelta(days=hari_w30 - 1)
    prods = (
        await s.execute(
            text(
                "SELECT p.id, p.name, p.price, p.kemasan_cost, "
                " coalesce(sum(ti.subtotal) FILTER (WHERE t.id IS NOT NULL), 0) AS omzet "
                "FROM products p "
                "LEFT JOIN transaction_items ti ON ti.product_id = p.id "
                "LEFT JOIN transactions t ON t.id = ti.transaction_id "
                " AND t.deleted_at IS NULL AND t.tag = 'usaha' AND t.type = 'sale' "
                " AND t.occurred_on BETWEEN :start AND :as_of "
                "WHERE p.active GROUP BY p.id"
            ),
            {"start": start, "as_of": as_of},
        )
    ).all()
    recipes = (
        await s.execute(
            text(
                "SELECT r.product_id, r.qty_per_unit, im.last_unit_price "
                "FROM recipes r JOIN item_master im ON im.id = r.item_master_id"
            )
        )
    ).all()
    lines: dict[UUID, list[RecipeLineInput]] = {}
    for r in recipes:
        lines.setdefault(r.product_id, []).append(
            RecipeLineInput(Decimal(r.qty_per_unit), int(r.last_unit_price))
        )
    out = []
    for p in prods:
        margin = compute_product_margin(int(p.price), int(p.kemasan_cost), lines.get(p.id, []))
        out.append(ProductWindow(p.name, int(p.omzet), margin.margin_pct))
    return tuple(out)


# ----------------------------------------------------------------------------- anomali dan masalah


def _anomaly_facts(a: Anomaly) -> str:
    return json.dumps({"summary": a.summary, **jsonable(a.facts)})


async def sync_anomalies(s: AsyncSession, bid: UUID, found: list[Anomaly]) -> None:
    """Simpan anomali; kejadian yang sama (event_key) diperbarui hanya bila masih 'baru'."""
    for a in found:
        await s.execute(
            text(
                "INSERT INTO anomalies (business_id, code, severity, event_key, facts) "
                "VALUES (:bid, :code, :sev, :ek, CAST(:facts AS jsonb)) "
                "ON CONFLICT ON CONSTRAINT anomalies_event_uq DO UPDATE "
                "SET severity = EXCLUDED.severity, facts = EXCLUDED.facts "
                "WHERE anomalies.status = 'baru'"
            ),
            {
                "bid": bid,
                "code": a.code,
                "sev": a.severity,
                "ek": a.event_key,
                "facts": _anomaly_facts(a),
            },
        )


async def count_a_tinggi(s: AsyncSession, as_of: date) -> int:
    """Anomali Tinggi 30 hari terakhir yang belum ditandai 'wajar' (PRD 3.7, indikator E)."""
    return int(
        (
            await s.execute(
                text(
                    "SELECT count(*) FROM anomalies WHERE severity = 'Tinggi' "
                    "AND status <> 'wajar' AND created_at::date >= :since"
                ),
                {"since": as_of - timedelta(days=30)},
            )
        ).scalar_one()
    )


def _problem_facts(p: Problem) -> dict[str, Any]:
    return {
        "title": p.title,
        "summary": p.summary,
        "dampak_rp": p.dampak_rp,
        "target_weeks": p.target_weeks,
        "values": jsonable(p.facts),
    }


async def sync_problems(s: AsyncSession, bid: UUID, problems: list[Problem], as_of: date) -> None:
    """Selaraskan tabel problems dengan hasil Rule Engine (PRD 3.8).

    - Masalah baru: baris 'aktif'. Masalah yang masih terpicu: angkanya diperbarui.
    - 'diabaikan' tetap tersembunyi sampai `snoozed_until` lewat.
    - Tidak terpicu lagi: `clear_since` dicatat; 'selesai' bila sudah >= 7 hari tidak terpicu
      pada evaluasi berikutnya. Evaluasi terjadi setiap versi data baru dan pekerjaan malam
      (Tahap 5), sehingga "7 hari berturut-turut" diperiksa pada titik-titik evaluasi itu."""
    rows = (
        await s.execute(
            text(
                "SELECT id, rule_id, severity, dampak, kemudahan, priority, rank, trigger_value, "
                "facts, status, snoozed_until, clear_since FROM problems "
                "WHERE status IN ('aktif', 'diabaikan')"
            )
        )
    ).all()
    by_rule = {r.rule_id: r for r in rows}
    seen: set[str] = set()
    rank = 0
    for p in problems:
        seen.add(p.rule_id)
        row = by_rule.get(p.rule_id)
        facts_json = _problem_facts(p)
        trig = p.trigger_value
        if row is None:
            status, snoozed = "aktif", None
        elif row.status == "diabaikan" and row.snoozed_until and row.snoozed_until > as_of:
            status, snoozed = "diabaikan", row.snoozed_until
        else:
            status, snoozed = "aktif", None
        new_rank = None
        if status == "aktif":
            rank += 1
            new_rank = rank
        if row is None:
            await s.execute(
                text(
                    "INSERT INTO problems (business_id, rule_id, severity, dampak, kemudahan, "
                    "priority, rank, trigger_value, facts, status) VALUES (:bid, :rid, :sev, :d, "
                    ":k, :pr, :rk, :tv, CAST(:facts AS jsonb), 'aktif')"
                ),
                {
                    "bid": bid,
                    "rid": p.rule_id,
                    "sev": p.severity,
                    "d": p.dampak,
                    "k": p.kemudahan,
                    "pr": p.priority,
                    "rk": new_rank,
                    "tv": trig,
                    "facts": json.dumps(facts_json),
                },
            )
            continue
        unchanged = (
            row.severity == p.severity
            and row.dampak == p.dampak
            and row.kemudahan == p.kemudahan
            and row.priority == p.priority
            and row.rank == new_rank
            and row.status == status
            and row.clear_since is None
            and as_json(row.facts) == facts_json
            and (row.trigger_value == trig or (row.trigger_value is None and trig is None))
        )
        if unchanged:
            continue
        await s.execute(
            text(
                "UPDATE problems SET severity = :sev, dampak = :d, kemudahan = :k, "
                "priority = :pr, rank = :rk, trigger_value = :tv, "
                "facts = CAST(:facts AS jsonb), status = :st, snoozed_until = :sn, "
                "clear_since = NULL WHERE id = :id"
            ),
            {
                "id": row.id,
                "sev": p.severity,
                "d": p.dampak,
                "k": p.kemudahan,
                "pr": p.priority,
                "rk": new_rank,
                "tv": trig,
                "facts": json.dumps(facts_json),
                "st": status,
                "sn": snoozed,
            },
        )
    for rule_id, row in by_rule.items():
        if rule_id in seen:
            continue
        clear = row.clear_since or as_of
        if (as_of - clear).days >= RESOLVE_AFTER_DAYS:
            await s.execute(
                text(
                    "UPDATE problems SET status = 'selesai', rank = NULL, resolved_at = now() "
                    "WHERE id = :id"
                ),
                {"id": row.id},
            )
        elif row.clear_since is None or row.rank is not None:
            await s.execute(
                text("UPDATE problems SET clear_since = :c, rank = NULL WHERE id = :id"),
                {"id": row.id, "c": clear},
            )


# ----------------------------------------------------------------------------- evaluasi


async def compute_current(
    s: AsyncSession, bid: UUID, data: EngineInput | None = None
) -> tuple[EngineInput, Diagnosis]:
    """Hitung diagnosis saat ini tanpa cache dan tanpa menulis apa pun."""
    data = data or await load_engine_input(s, bid)
    a_tinggi = await count_a_tinggi(s, data.as_of)
    return data, diagnose(data.ledger, data.profile, data.as_of, data.config, a_tinggi)


async def _cached_run(s: AsyncSession, key: dict[str, Any]) -> DiagnosisOut | None:
    row = (
        await s.execute(
            text(
                "SELECT indicators, details FROM score_runs WHERE business_id = :bid "
                "AND data_version = :dv AND as_of = :as_of AND config_version = :cv"
            ),
            key,
        )
    ).first()
    if row is None:
        return None
    details = dict(as_json(row.details))
    details["indicators"] = as_json(row.indicators)
    return DiagnosisOut.model_validate(details)


async def ensure_evaluation(bid: UUID) -> DiagnosisOut:
    async with tenant_session(bid) as s:
        data = await load_engine_input(s, bid)
        key = {
            "bid": bid,
            "dv": data.data_version,
            "as_of": data.as_of,
            "cv": data.config_version,
        }
        cached = await _cached_run(s, key)
        if cached is not None:
            return cached
        # Satu evaluasi per usaha pada satu waktu: dua permintaan serentak pada versi data baru
        # tidak boleh sama-sama menyisipkan masalah. Lock dilepas saat transaksi selesai.
        await s.execute(text("SELECT pg_advisory_xact_lock(hashtext(:k))"), {"k": f"eval:{bid}"})
        cached = await _cached_run(s, key)
        if cached is not None:
            return cached

        params, kemudahan, enabled = await load_rule_config(s)
        await sync_anomalies(s, bid, evaluate_a01(data.ledger, data.as_of, params.get("A01")))
        _, diag = await compute_current(s, bid, data)
        products: tuple[ProductWindow, ...] = ()
        if diag.metrics is not None:
            products = await load_product_windows(s, data.as_of, diag.metrics.hari_w30)
        problems = evaluate_problems(
            data.ledger, data.profile, diag, data.as_of, products, params, kemudahan, enabled
        )
        await sync_problems(s, bid, problems, data.as_of)

        out = build_response(diag, data.data_version)
        payload = out.model_dump(mode="json")
        indicators = payload.pop("indicators")
        await s.execute(
            text(
                "INSERT INTO score_runs (business_id, data_version, as_of, config_version, "
                "score, is_provisional, confidence_k, confidence_level, hari_data, n_ind, "
                "indicators, details) VALUES (:bid, :dv, :as_of, :cv, :score, :prov, :k, :lvl, "
                ":hari, :n, CAST(:ind AS jsonb), CAST(:det AS jsonb)) "
                "ON CONFLICT ON CONSTRAINT score_runs_version_uq DO NOTHING"
            ),
            {
                **key,
                "score": diag.score,
                "prov": diag.is_provisional,
                "k": diag.confidence.k,
                "lvl": diag.confidence.level,
                "hari": diag.hari_data,
                "n": diag.n_ind,
                "ind": json.dumps(indicators),
                "det": json.dumps(payload),
            },
        )
        return out
