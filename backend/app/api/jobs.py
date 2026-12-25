"""Status dan unduhan pekerjaan ekspor atau hapus akun (PRD 5.3: GET /jobs/{id})."""

from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Request
from fastapi.responses import Response
from pydantic import BaseModel
from sqlalchemy import text

from app.core.crypto import decrypt_bytes
from app.core.db import plain_session
from app.core.deps import get_current_user_id
from app.core.errors import AppError
from app.core.storage import get_storage
from app.services.audit import audit

router = APIRouter(prefix="/jobs", tags=["jobs"])


class JobOut(BaseModel):
    id: UUID
    type: str
    status: str
    created_at: datetime
    finished_at: datetime | None
    expires_at: datetime | None
    download_url: str | None
    error: str | None


async def _load(user_id: UUID, job_id: UUID):  # noqa: ANN202
    async with plain_session() as s:
        row = (
            await s.execute(
                text(
                    "SELECT id, type, status, created_at, finished_at, expires_at, result_key, "
                    "error FROM jobs WHERE id = :id AND user_id = :u"
                ),
                {"id": job_id, "u": user_id},
            )
        ).first()
    if row is None:
        raise AppError(404, "JOB_NOT_FOUND", "Pekerjaan tidak ditemukan.")
    return row


def _available(row) -> bool:  # noqa: ANN001
    return (
        row.status == "done"
        and row.result_key is not None
        and (row.expires_at is None or row.expires_at > datetime.now(UTC))
    )


@router.get("/{job_id}", response_model=JobOut)
async def get_job(job_id: UUID, user_id: Annotated[UUID, Depends(get_current_user_id)]) -> JobOut:
    row = await _load(user_id, job_id)
    return JobOut(
        id=row.id,
        type=row.type,
        status=row.status,
        created_at=row.created_at,
        finished_at=row.finished_at,
        expires_at=row.expires_at,
        download_url=f"/api/v1/jobs/{row.id}/download" if _available(row) else None,
        error=row.error,
    )


@router.get("/{job_id}/download")
async def download_job(
    job_id: UUID, request: Request, user_id: Annotated[UUID, Depends(get_current_user_id)]
) -> Response:
    row = await _load(user_id, job_id)
    if row.type != "export" or row.status != "done":
        raise AppError(409, "JOB_NOT_READY", "Berkas belum tersedia.")
    if not _available(row):
        raise AppError(410, "EXPORT_EXPIRED", "Tautan unduhan sudah kedaluwarsa. Buat ekspor baru.")
    data = decrypt_bytes(get_storage().get(row.result_key), user_id)
    await audit(
        "account.export_downloaded",
        user_id=user_id,
        entity="job",
        entity_id=str(job_id),
        request=request,
    )
    return Response(
        content=data,
        media_type="application/json",
        headers={"Content-Disposition": f'attachment; filename="bussnapp-export-{job_id}.json"'},
    )
