"""Pekerjaan latar: ekspor data dan hapus akun (PRD A-04, PDP-07), serta antrean arq.

Tanpa worker (BACKGROUND_JOBS=false) pekerjaan dijalankan di proses API lewat BackgroundTasks,
sehingga fitur tetap berfungsi di dev dan tes. Dengan worker, pekerjaan diantrekan ke Redis.
"""

import logging
import time
from datetime import UTC, datetime, timedelta
from typing import Any
from uuid import UUID

from fastapi import BackgroundTasks
from sqlalchemy import text

from app.core.config import get_settings
from app.core.crypto import encrypt_bytes
from app.core.db import plain_session
from app.core.storage import get_storage
from app.services import account

log = logging.getLogger(__name__)


async def create_job(user_id: UUID, business_id: UUID | None, job_type: str) -> UUID:
    async with plain_session() as s:
        return (
            await s.execute(
                text(
                    "INSERT INTO jobs (user_id, business_id, type) VALUES (:u, :b, :t) RETURNING id"
                ),
                {"u": user_id, "b": business_id, "t": job_type},
            )
        ).scalar_one()


async def _set_status(job_id: UUID, status: str, **fields: Any) -> None:
    sets = ["status = :st"]
    params: dict[str, Any] = {"id": job_id, "st": status}
    if status in ("done", "failed"):
        sets.append("finished_at = now()")
    for k, v in fields.items():
        sets.append(f"{k} = :{k}")
        params[k] = v
    async with plain_session() as s:
        await s.execute(text(f"UPDATE jobs SET {', '.join(sets)} WHERE id = :id"), params)


async def run_job(job_id: UUID) -> None:
    """Jalankan satu pekerjaan sampai selesai; detail galat tidak dibocorkan ke pengguna."""
    async with plain_session() as s:
        job = (
            await s.execute(
                text("SELECT id, user_id, business_id, type, status FROM jobs WHERE id = :id"),
                {"id": job_id},
            )
        ).first()
    if job is None or job.status not in ("queued", "failed"):
        return
    await _set_status(job_id, "running")
    try:
        if job.type == "export":
            doc = await account.build_export(job.user_id, job.business_id)
            key = f"exports/{job.user_id}/{job_id}.json.enc"
            get_storage().put(key, encrypt_bytes(account.export_bytes(doc), job.user_id))
            ttl = get_settings().export_ttl_hours
            await _set_status(
                job_id, "done", result_key=key, expires_at=datetime.now(UTC) + timedelta(hours=ttl)
            )
        elif job.type == "delete_account":
            await account.delete_account_data(job.user_id, job.business_id)
            await _set_status(job_id, "done")
        else:
            await _set_status(job_id, "failed", error="jenis pekerjaan tidak dikenal")
    except Exception:
        log.exception("pekerjaan %s gagal", job_id)
        await _set_status(
            job_id, "failed", error="pekerjaan gagal; coba lagi atau hubungi dukungan"
        )


_pool: Any = None
_pool_failed_at: float | None = None
POOL_RETRY_AFTER_SECONDS = 30.0


async def _arq_pool() -> Any:
    """Kolam arq malas. Bila Redis tak terjangkau, jangan coba lagi selama 30 detik agar penulisan
    data tidak ikut melambat."""
    global _pool, _pool_failed_at
    if _pool is not None:
        return _pool
    if (
        _pool_failed_at is not None
        and time.monotonic() - _pool_failed_at < POOL_RETRY_AFTER_SECONDS
    ):
        raise ConnectionError("Redis tidak tersedia (percobaan terakhir gagal)")
    from arq import create_pool
    from arq.connections import RedisSettings

    settings = RedisSettings.from_dsn(get_settings().redis_url)
    settings.conn_retries, settings.conn_retry_delay, settings.conn_timeout = 1, 0.2, 1
    try:
        _pool = await create_pool(settings)
    except Exception:
        _pool_failed_at = time.monotonic()
        raise
    return _pool


async def reset_pool() -> None:
    """Untuk tes: tutup kolam dan lupakan kegagalan sebelumnya."""
    global _pool, _pool_failed_at
    if _pool is not None:
        await _pool.aclose()
    _pool, _pool_failed_at = None, None


async def dispatch_job(job_id: UUID, background: BackgroundTasks) -> None:
    """Antrekan ke worker arq bila aktif; bila Redis gagal atau worker nonaktif, jalankan di
    proses API setelah respons agar permintaan pengguna tidak hilang."""
    if get_settings().background_jobs:
        try:
            pool = await _arq_pool()
            await pool.enqueue_job("run_job_task", str(job_id))
            return
        except Exception:
            log.warning(
                "antrean arq gagal; menjalankan pekerjaan %s di proses API", job_id, exc_info=True
            )
    background.add_task(run_job, job_id)


async def schedule_recompute(business_id: UUID) -> None:
    """Hitung ulang Rule Engine 5 detik setelah penulisan terakhir (PRD 7.2).

    `_job_id` yang sama menggabungkan banyak penulisan beruntun menjadi satu pekerjaan.
    Kegagalan Redis tidak boleh menggagalkan penulisan data; hasil tetap dihitung saat dibaca."""
    if not get_settings().background_jobs:
        return
    try:
        pool = await _arq_pool()
        await pool.enqueue_job(
            "recompute_task", str(business_id), _job_id=f"recompute:{business_id}", _defer_by=5
        )
    except Exception:
        log.warning("gagal menjadwalkan hitung ulang untuk %s", business_id, exc_info=True)
