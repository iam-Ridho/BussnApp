"""Retensi data (PRD 8.2, PDP-05): gambar struk 30 hari setelah konfirmasi, chat 90 hari,
berkas ekspor kedaluwarsa. Setiap fungsi menerima `now` agar dapat diuji tanpa menunggu."""

from datetime import UTC, datetime, timedelta
from uuid import UUID

from sqlalchemy import text

from app.core.db import plain_session, tenant_session
from app.core.storage import get_storage

IMAGE_RETENTION = timedelta(days=30)
CHAT_RETENTION = timedelta(days=90)


async def purge_receipt_images(bid: UUID, now: datetime | None = None) -> int:
    """Hapus objek gambar yang sudah lewat 30 hari sejak konfirmasi (atau sejak pindai bila tak
    pernah dikonfirmasi), lalu catat `image_deleted_at`. Baris struk dan data hasil OCR tetap."""
    now = now or datetime.now(UTC)
    cutoff = now - IMAGE_RETENTION
    storage = get_storage()
    async with tenant_session(bid) as s:
        rows = (
            await s.execute(
                text(
                    "SELECT id, image_key FROM receipts WHERE image_deleted_at IS NULL "
                    "AND image_key IS NOT NULL AND coalesce(confirmed_at, created_at) <= :cutoff"
                ),
                {"cutoff": cutoff},
            )
        ).all()
        for r in rows:
            storage.delete(r.image_key)
            await s.execute(
                text("UPDATE receipts SET image_deleted_at = :now WHERE id = :id"),
                {"now": now, "id": r.id},
            )
    return len(rows)


async def purge_chat(bid: UUID, now: datetime | None = None) -> int:
    now = now or datetime.now(UTC)
    async with tenant_session(bid) as s:
        res = await s.execute(
            text("DELETE FROM chat_messages WHERE created_at < :cutoff"),
            {"cutoff": now - CHAT_RETENTION},
        )
    return res.rowcount or 0


async def purge_expired_exports(now: datetime | None = None) -> int:
    now = now or datetime.now(UTC)
    storage = get_storage()
    async with plain_session() as s:
        rows = (
            await s.execute(
                text(
                    "SELECT id, result_key FROM jobs WHERE result_key IS NOT NULL "
                    "AND expires_at IS NOT NULL AND expires_at <= :now"
                ),
                {"now": now},
            )
        ).all()
        for r in rows:
            storage.delete(r.result_key)
            await s.execute(text("UPDATE jobs SET result_key = NULL WHERE id = :id"), {"id": r.id})
    return len(rows)
