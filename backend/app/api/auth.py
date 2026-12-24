"""Endpoint autentikasi: register, login, refresh, logout (PRD A-02, A-03, 5.3)."""

import asyncio
import math
from datetime import UTC, datetime, timedelta
from functools import cache
from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError

from app.core.config import get_settings
from app.core.db import plain_session
from app.core.deps import resolve_user_business_id
from app.core.errors import AppError
from app.core.security import (
    create_access_token,
    generate_refresh_token,
    hash_password,
    hash_refresh_token,
    verify_password,
)
from app.services.audit import audit

router = APIRouter(prefix="/auth", tags=["auth"])

MAX_FAILED_LOGINS = 5
LOCK_DURATION = timedelta(minutes=15)
# Pemakaian ulang token refresh lama dalam jeda ini dianggap percobaan ulang yang wajar
# (respons hilang di jaringan), bukan pencurian token.
REUSE_GRACE = timedelta(seconds=10)


@cache
def _dummy_hash() -> str:
    # Dipakai saat email tidak ditemukan, supaya waktu respons tidak membocorkan
    # apakah sebuah email terdaftar.
    return hash_password("kata-sandi-palsu-untuk-menyamakan-waktu")


# Argon2 memakai CPU ~50-100 ms. Di thread terpisah agar event loop tidak macet.
async def _verify(stored_hash: str, plain: str) -> bool:
    return await asyncio.to_thread(verify_password, stored_hash, plain)


def _invalid_credentials() -> AppError:
    return AppError(401, "INVALID_CREDENTIALS", "Email atau kata sandi salah.")


class ConsentIn(BaseModel):
    type: Literal["financial_processing", "ai_processing"]
    version: str = Field(min_length=1, max_length=32)
    granted: bool


class RegisterIn(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=8, max_length=128)
    consents: list[ConsentIn] = Field(min_length=1)


class RegisterOut(BaseModel):
    user_id: UUID


class LoginIn(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=1, max_length=128)


class TokenOut(BaseModel):
    access_token: str
    refresh_token: str
    expires_in: int


class RefreshIn(BaseModel):
    refresh_token: str = Field(min_length=1)


def _normalize_email(email: str) -> str:
    cleaned = email.strip().lower()
    if "@" not in cleaned or "." not in cleaned.split("@", 1)[1]:
        raise AppError(
            422,
            "VALIDATION_ERROR",
            "Format email tidak valid.",
            {"email": "Tidak valid"},
        )
    return cleaned


@router.post("/register", response_model=RegisterOut, status_code=status.HTTP_201_CREATED)
async def register(body: RegisterIn, request: Request) -> RegisterOut:
    email = _normalize_email(body.email)
    by_type = {c.type: c for c in body.consents}
    fin = by_type.get("financial_processing")
    if fin is None or not fin.granted:
        raise AppError(
            422,
            "CONSENT_REQUIRED",
            "Persetujuan pemrosesan data keuangan wajib disetujui.",
            {"consents": "financial_processing harus granted=true"},
        )

    pw_hash = hash_password(body.password)
    try:
        async with plain_session() as s:
            user_id = (
                await s.execute(
                    text(
                        "INSERT INTO users (email, password_hash) "
                        "VALUES (:email, :pw_hash) RETURNING id"
                    ),
                    {"email": email, "pw_hash": pw_hash},
                )
            ).scalar_one()
            for c in by_type.values():
                await s.execute(
                    text(
                        "INSERT INTO consents (user_id, type, version, granted) "
                        "VALUES (:uid, :type, :version, :granted)"
                    ),
                    {"uid": user_id, "type": c.type, "version": c.version, "granted": c.granted},
                )
    except IntegrityError as exc:
        raise AppError(409, "EMAIL_EXISTS", "Email sudah terdaftar.") from exc

    await audit("auth.register", user_id=user_id, request=request)
    return RegisterOut(user_id=user_id)


@router.post("/login", response_model=TokenOut)
async def login(body: LoginIn, request: Request) -> TokenOut:
    email = _normalize_email(body.email)
    now = datetime.now(UTC)
    failed = False

    async with plain_session() as s:
        row = (
            await s.execute(
                text(
                    "SELECT id, password_hash, locked_until FROM users "
                    "WHERE lower(email) = :email AND deleted_at IS NULL"
                ),
                {"email": email},
            )
        ).first()

        if row is None:
            await _verify(_dummy_hash(), body.password)  # samakan waktu dengan kasus lain
            await audit("auth.login_failed", request=request, meta={"reason": "unknown_account"})
            raise _invalid_credentials()

        # Akun terkunci ditolak SEBELUM kata sandi diperiksa: sandi benar pun tidak berguna
        # bagi penebak selama kunci aktif.
        if row.locked_until is not None and row.locked_until > now:
            seconds = math.ceil((row.locked_until - now).total_seconds())
            await audit("auth.login_locked", user_id=row.id, request=request)
            raise AppError(
                429,
                "ACCOUNT_LOCKED",
                f"Terlalu banyak percobaan gagal. Coba lagi dalam {math.ceil(seconds / 60)} menit.",
                headers={"Retry-After": str(seconds)},
            )

        if not await _verify(row.password_hash, body.password):
            # Satu UPDATE atomik: tambah hitungan, kunci bila mencapai batas.
            await s.execute(
                text(
                    "UPDATE users SET "
                    " failed_login_count = CASE WHEN failed_login_count + 1 >= :max "
                    "   THEN 0 ELSE failed_login_count + 1 END, "
                    " locked_until = CASE WHEN failed_login_count + 1 >= :max "
                    "   THEN :until ELSE locked_until END "
                    "WHERE id = :id"
                ),
                {"max": MAX_FAILED_LOGINS, "until": now + LOCK_DURATION, "id": row.id},
            )
            failed = True
        else:
            await s.execute(
                text("UPDATE users SET failed_login_count = 0, locked_until = NULL WHERE id = :id"),
                {"id": row.id},
            )

    # PENTING: galat dilempar SETELAH transaksi tersimpan. Jika dilempar di dalam blok
    # `async with`, transaksi di-rollback dan hitungan gagal login ikut hilang.
    if failed:
        await audit(
            "auth.login_failed", user_id=row.id, request=request, meta={"reason": "password"}
        )
        raise _invalid_credentials()

    user_id: UUID = row.id
    business_id = await resolve_user_business_id(user_id)
    access_token, expires_in = create_access_token(user_id, business_id)
    raw_refresh, refresh_hash = generate_refresh_token()
    expires_at = now + timedelta(days=get_settings().jwt_refresh_ttl_days)

    async with plain_session() as s:
        await s.execute(
            text(
                "INSERT INTO refresh_tokens (user_id, token_hash, expires_at) "
                "VALUES (:uid, :th, :exp)"
            ),
            {"uid": user_id, "th": refresh_hash, "exp": expires_at},
        )

    await audit("auth.login", user_id=user_id, business_id=business_id, request=request)
    return TokenOut(access_token=access_token, refresh_token=raw_refresh, expires_in=expires_in)


@router.post("/refresh", response_model=TokenOut)
async def refresh(body: RefreshIn) -> TokenOut:
    token_hash = hash_refresh_token(body.refresh_token)
    now = datetime.now(UTC)
    invalid = False

    async with plain_session() as s:
        # "Klaim" token dengan SATU UPDATE atomik. Jika beberapa permintaan datang bersamaan
        # dengan token yang sama, database hanya meloloskan satu.
        claimed = (
            await s.execute(
                text(
                    "UPDATE refresh_tokens rt SET revoked_at = :now "
                    "FROM users u "
                    "WHERE rt.token_hash = :th AND rt.revoked_at IS NULL "
                    "  AND rt.expires_at > :now "
                    "  AND u.id = rt.user_id AND u.deleted_at IS NULL "
                    "RETURNING rt.user_id"
                ),
                {"th": token_hash, "now": now},
            )
        ).first()

        if claimed is None:
            invalid = True
            old = (
                await s.execute(
                    text("SELECT user_id, revoked_at FROM refresh_tokens WHERE token_hash = :th"),
                    {"th": token_hash},
                )
            ).first()
            # Token yang SUDAH dicabut dipakai lagi setelah jeda: tanda token bocor.
            # Cabut semua sesi pengguna itu.
            if (
                old is not None
                and old.revoked_at is not None
                and now - old.revoked_at > REUSE_GRACE
            ):
                await s.execute(
                    text(
                        "UPDATE refresh_tokens SET revoked_at = :now "
                        "WHERE user_id = :uid AND revoked_at IS NULL"
                    ),
                    {"now": now, "uid": old.user_id},
                )
        else:
            user_id: UUID = claimed.user_id
            raw_refresh, new_hash = generate_refresh_token()
            expires_at = now + timedelta(days=get_settings().jwt_refresh_ttl_days)
            await s.execute(
                text(
                    "INSERT INTO refresh_tokens (user_id, token_hash, expires_at) "
                    "VALUES (:uid, :th, :exp)"
                ),
                {"uid": user_id, "th": new_hash, "exp": expires_at},
            )

    if invalid:
        raise AppError(
            401,
            "INVALID_REFRESH_TOKEN",
            "Refresh token tidak valid atau kedaluwarsa.",
        )

    business_id = await resolve_user_business_id(user_id)
    access_token, expires_in = create_access_token(user_id, business_id)
    return TokenOut(access_token=access_token, refresh_token=raw_refresh, expires_in=expires_in)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(body: RefreshIn) -> None:
    token_hash = hash_refresh_token(body.refresh_token)
    async with plain_session() as s:
        await s.execute(
            text(
                "UPDATE refresh_tokens SET revoked_at = :now "
                "WHERE token_hash = :th AND revoked_at IS NULL"
            ),
            {"now": datetime.now(UTC), "th": token_hash},
        )
