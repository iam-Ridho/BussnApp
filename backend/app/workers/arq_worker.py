"""Worker arq (PRD 7.2). Jalankan: `uv run arq app.workers.arq_worker.WorkerSettings`.

Pekerjaan terjadwal dijalankan per jam lalu disaring menurut jam lokal tiap usaha, sehingga benar
untuk WIB, WITA, dan WIT tanpa bergantung zona waktu server:
- 02:00 lokal: hitung ulang malam (memajukan siklus masalah) dan hapus berkas ekspor kedaluwarsa
- 03:00 lokal: retensi gambar struk (30 hari) dan chat (90 hari)
- 23:xx lokal pada hari terakhir bulan: snapshot skor bulanan
"""

import logging
from datetime import datetime
from typing import Any
from uuid import UUID
from zoneinfo import ZoneInfo

from arq import cron
from arq.connections import RedisSettings
from sqlalchemy import text

from app.core.config import get_settings
from app.core.db import plain_session
from app.services import retention, snapshots
from app.services.evaluation import ensure_evaluation
from app.services.jobs import run_job

log = logging.getLogger(__name__)


async def list_businesses() -> list[tuple[UUID, str]]:
    async with plain_session() as s:
        rows = (await s.execute(text("SELECT id, timezone FROM list_business_ids()"))).all()
    return [(r.id, r.timezone) for r in rows]


def local_now(tz: str) -> datetime:
    try:
        return datetime.now(ZoneInfo(tz))
    except Exception:
        return datetime.now(ZoneInfo("Asia/Makassar"))


async def run_job_task(ctx: dict[str, Any], job_id: str) -> None:
    await run_job(UUID(job_id))


async def recompute_task(ctx: dict[str, Any], business_id: str) -> None:
    await ensure_evaluation(UUID(business_id))


async def nightly_task(ctx: dict[str, Any]) -> None:
    for bid, tz in await list_businesses():
        if local_now(tz).hour != 2:
            continue
        try:
            await ensure_evaluation(bid)
        except Exception:
            log.exception("hitung ulang malam gagal untuk %s", bid)
    await retention.purge_expired_exports()


async def retention_task(ctx: dict[str, Any]) -> None:
    for bid, tz in await list_businesses():
        if local_now(tz).hour != 3:
            continue
        try:
            await retention.purge_receipt_images(bid)
            await retention.purge_chat(bid)
        except Exception:
            log.exception("retensi gagal untuk %s", bid)


async def monthly_snapshot_task(ctx: dict[str, Any]) -> None:
    for bid, tz in await list_businesses():
        now = local_now(tz)
        if now.hour != 23 or not snapshots.is_last_day_of_month(now.date()):
            continue
        try:
            await snapshots.snapshot_month(bid)
        except Exception:
            log.exception("snapshot bulanan gagal untuk %s", bid)


class WorkerSettings:
    functions = [run_job_task, recompute_task]
    cron_jobs = [
        cron(nightly_task, minute={0}),
        cron(retention_task, minute={5}),
        cron(monthly_snapshot_task, minute={59}),
    ]
    redis_settings = RedisSettings.from_dsn(get_settings().redis_url)
    keep_result = 0  # hasil dibuang segera agar job_id hitung ulang dapat dijadwalkan lagi
    max_jobs = 10
    job_timeout = 600
