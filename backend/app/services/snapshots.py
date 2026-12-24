"""Snapshot skor bulanan (PRD 3.6, E1-04): skor non-sementara pada akhir bulan."""

from datetime import date
from uuid import UUID

from sqlalchemy import text

from app.core.db import tenant_session
from app.services.evaluation import ensure_evaluation


async def snapshot_month(bid: UUID) -> bool:
    """Simpan skor terbaru sebagai snapshot bulan berjalan bila bukan sementara. Idempoten:
    pemanggilan ulang pada bulan yang sama memperbarui baris yang sama."""
    diag = await ensure_evaluation(bid)
    if diag.is_provisional:
        return False
    month = diag.as_of.replace(day=1)
    async with tenant_session(bid) as s:
        run_id = (
            await s.execute(
                text(
                    "SELECT id FROM score_runs WHERE data_version = :dv AND as_of = :as_of "
                    "ORDER BY created_at DESC LIMIT 1"
                ),
                {"dv": diag.data_version, "as_of": diag.as_of},
            )
        ).scalar_one_or_none()
        if run_id is None:
            return False
        await s.execute(
            text(
                "INSERT INTO score_snapshots (business_id, month, score_run_id) "
                "VALUES (:b, :m, :r) ON CONFLICT ON CONSTRAINT score_snapshots_month_uq "
                "DO UPDATE SET score_run_id = EXCLUDED.score_run_id"
            ),
            {"b": bid, "m": month, "r": run_id},
        )
    return True


def is_last_day_of_month(today: date) -> bool:
    from datetime import timedelta

    return (today + timedelta(days=1)).day == 1
