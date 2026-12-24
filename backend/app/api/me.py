"""Endpoint pengguna & persetujuan privasi: GET /me, PUT /me/consents (PRD A-03, 5.3)."""

from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, BackgroundTasks, Depends, Request
from pydantic import BaseModel, Field
from sqlalchemy import text

from app.core.db import plain_session, tenant_session
from app.core.deps import get_current_user_id, resolve_user_business_id
from app.core.errors import AppError
from app.services import account, jobs
from app.services.audit import audit

router = APIRouter(prefix="/me", tags=["me"])


class UserOut(BaseModel):
    id: UUID
    email: str
    created_at: datetime


class ConsentOut(BaseModel):
    type: Literal["financial_processing", "ai_processing"]
    version: str
    granted: bool
    created_at: datetime


class BusinessSummaryOut(BaseModel):
    id: UUID
    name: str | None
    jenis_usaha: str
    lama_usaha_bulan: int
    jumlah_karyawan: int
    nib_status: str
    rekening_terpisah: bool
    modal_awal: int
    setup_complete: bool
    data_version: int


class MeOut(BaseModel):
    user: UserOut
    business: BusinessSummaryOut | None
    consents: list[ConsentOut]


class ConsentUpdateIn(BaseModel):
    type: Literal["financial_processing", "ai_processing"]
    version: str = Field(min_length=1, max_length=32)
    granted: bool


class ConsentsListOut(BaseModel):
    consents: list[ConsentOut]


async def _fetch_latest_consents(user_id: UUID) -> list[ConsentOut]:
    async with plain_session() as s:
        rows = (
            await s.execute(
                text(
                    "SELECT DISTINCT ON (type) type, version, granted, created_at "
                    "FROM consents WHERE user_id = :uid "
                    "ORDER BY type, created_at DESC"
                ),
                {"uid": user_id},
            )
        ).all()
    return [
        ConsentOut(type=r.type, version=r.version, granted=r.granted, created_at=r.created_at)
        for r in rows
    ]


@router.get("", response_model=MeOut)
async def get_me(user_id: Annotated[UUID, Depends(get_current_user_id)]) -> MeOut:
    async with plain_session() as s:
        u = (
            await s.execute(
                text("SELECT id, email, created_at FROM users WHERE id = :uid"),
                {"uid": user_id},
            )
        ).one()

    bid = await resolve_user_business_id(user_id)
    business: BusinessSummaryOut | None = None
    if bid is not None:
        async with tenant_session(bid) as ts:
            b = (
                await ts.execute(
                    text(
                        "SELECT id, name, jenis_usaha, lama_usaha_bulan, jumlah_karyawan, "
                        "nib_status, rekening_terpisah, modal_awal, setup_complete, data_version "
                        "FROM businesses WHERE id = :bid"
                    ),
                    {"bid": bid},
                )
            ).first()
        if b is not None:
            business = BusinessSummaryOut(
                id=b.id,
                name=b.name,
                jenis_usaha=b.jenis_usaha,
                lama_usaha_bulan=b.lama_usaha_bulan,
                jumlah_karyawan=b.jumlah_karyawan,
                nib_status=b.nib_status,
                rekening_terpisah=b.rekening_terpisah,
                modal_awal=b.modal_awal,
                setup_complete=b.setup_complete,
                data_version=b.data_version,
            )

    consents = await _fetch_latest_consents(user_id)
    return MeOut(
        user=UserOut(id=u.id, email=u.email, created_at=u.created_at),
        business=business,
        consents=consents,
    )


@router.put("/consents", response_model=ConsentsListOut)
async def update_consent(
    body: ConsentUpdateIn,
    request: Request,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> ConsentsListOut:
    async with plain_session() as s:
        await s.execute(
            text(
                "INSERT INTO consents (user_id, type, version, granted) "
                "VALUES (:uid, :type, :version, :granted)"
            ),
            {"uid": user_id, "type": body.type, "version": body.version, "granted": body.granted},
        )
    await audit(
        "consent.update",
        user_id=user_id,
        request=request,
        meta={"type": body.type, "version": body.version, "granted": body.granted},
    )
    return ConsentsListOut(consents=await _fetch_latest_consents(user_id))


class JobAcceptedOut(BaseModel):
    job_id: UUID
    status: str


class DeleteAccountIn(BaseModel):
    password: str = Field(min_length=1, max_length=256)


@router.post("/export", response_model=JobAcceptedOut, status_code=202)
async def export_my_data(
    background: BackgroundTasks,
    request: Request,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> JobAcceptedOut:
    """Ekspor seluruh data (JSON) sebagai pekerjaan latar; ambil lewat GET /jobs/{id}."""
    async with plain_session() as s:
        active = (
            await s.execute(
                text(
                    "SELECT id, status FROM jobs WHERE user_id = :u AND type = 'export' "
                    "AND status IN ('queued', 'running') ORDER BY created_at DESC LIMIT 1"
                ),
                {"u": user_id},
            )
        ).first()
    if active is not None:  # satu ekspor aktif per pengguna
        return JobAcceptedOut(job_id=active.id, status=active.status)
    business_id = await resolve_user_business_id(user_id)
    job_id = await jobs.create_job(user_id, business_id, "export")
    await audit(
        "account.export_requested",
        user_id=user_id,
        business_id=business_id,
        entity="job",
        entity_id=str(job_id),
        request=request,
    )
    await jobs.dispatch_job(job_id, background)
    return JobAcceptedOut(job_id=job_id, status="queued")


@router.delete("", response_model=JobAcceptedOut, status_code=202)
async def delete_my_account(
    body: DeleteAccountIn,
    background: BackgroundTasks,
    request: Request,
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> JobAcceptedOut:
    """Hapus akun dan seluruh data secara permanen. Akun langsung tidak bisa dipakai (token dan
    login ditolak); penghapusan data berjalan sebagai pekerjaan latar."""
    await account.verify_password_with_lock(user_id, body.password)
    business_id = await resolve_user_business_id(user_id)
    job_id = await jobs.create_job(user_id, business_id, "delete_account")
    await audit(
        "account.delete_requested",
        user_id=user_id,
        business_id=business_id,
        entity="job",
        entity_id=str(job_id),
        request=request,
    )
    async with plain_session() as s:
        res = await s.execute(
            text("UPDATE users SET deleted_at = now() WHERE id = :u AND deleted_at IS NULL"),
            {"u": user_id},
        )
        if res.rowcount == 0:
            raise AppError(409, "ALREADY_DELETING", "Penghapusan akun sedang diproses.")
        await s.execute(
            text(
                "UPDATE refresh_tokens SET revoked_at = now() WHERE user_id = :u "
                "AND revoked_at IS NULL"
            ),
            {"u": user_id},
        )
    await jobs.dispatch_job(job_id, background)
    return JobAcceptedOut(job_id=job_id, status="queued")
