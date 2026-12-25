"""Dependency autentikasi dan konteks usaha."""

from typing import Annotated
from uuid import UUID

import jwt
from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import text

from app.core.db import plain_session
from app.core.errors import AppError
from app.core.security import AccessTokenClaims, decode_access_token

_bearer = HTTPBearer(auto_error=False)


def get_token_claims(
    creds: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> AccessTokenClaims:
    if creds is None or not creds.credentials:
        raise AppError(401, "UNAUTHORIZED", "Token akses diperlukan.")
    try:
        return decode_access_token(creds.credentials)
    except jwt.ExpiredSignatureError as exc:
        raise AppError(401, "TOKEN_EXPIRED", "Token akses sudah kedaluwarsa.") from exc
    except (jwt.PyJWTError, ValueError) as exc:
        raise AppError(401, "INVALID_TOKEN", "Token akses tidak valid.") from exc


async def get_current_user_id(
    claims: Annotated[AccessTokenClaims, Depends(get_token_claims)],
) -> UUID:
    async with plain_session() as s:
        row = (
            await s.execute(
                text("SELECT id FROM users WHERE id = :uid AND deleted_at IS NULL"),
                {"uid": claims.user_id},
            )
        ).first()
    if row is None:
        raise AppError(401, "UNAUTHORIZED", "Akun tidak ditemukan atau sudah dihapus.")
    return claims.user_id


async def resolve_user_business_id(user_id: UUID) -> UUID | None:
    """Cari usaha milik pengguna lewat policy RLS `owner_lookup` (hanya SELECT di businesses).

    Tidak memakai fungsi SECURITY DEFINER: fungsi semacam itu mengembalikan kosong ketika
    pemilik tabel bukan superuser (FORCE ROW LEVEL SECURITY berlaku untuk pemilik)."""
    async with plain_session() as s:
        await s.execute(text("SELECT set_config('app.user_id', :u, true)"), {"u": str(user_id)})
        return (
            await s.execute(text("SELECT id FROM businesses WHERE user_id = :u"), {"u": user_id})
        ).scalar_one_or_none()


async def get_current_business_id(
    claims: Annotated[AccessTokenClaims, Depends(get_token_claims)],
    user_id: Annotated[UUID, Depends(get_current_user_id)],
) -> UUID:
    bid = claims.business_id or await resolve_user_business_id(user_id)
    if bid is None:
        raise AppError(404, "BUSINESS_NOT_FOUND", "Profil usaha belum diisi.")
    return bid
