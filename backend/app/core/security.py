"""Keamanan dasar: hash kata sandi, token akses (JWT), dan token refresh.

Modul ini tidak menyentuh database. Ia hanya membuat dan memeriksa nilai, supaya mudah diuji.
"""

import hashlib
import secrets
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError

from app.core.config import get_settings

_hasher = PasswordHasher()


def hash_password(plain: str) -> str:
    return _hasher.hash(plain)


def verify_password(stored_hash: str, plain: str) -> bool:
    """True hanya jika cocok. Hash rusak atau tidak dikenal diperlakukan sebagai tidak cocok."""
    try:
        return _hasher.verify(stored_hash, plain)
    except (VerificationError, InvalidHashError):
        return False


@dataclass(frozen=True)
class AccessTokenClaims:
    user_id: UUID
    business_id: UUID | None
    exp: datetime


def create_access_token(user_id: UUID, business_id: UUID | None = None) -> tuple[str, int]:
    """Buat JWT access token (HS256) beserta TTL dalam detik."""
    settings = get_settings()
    ttl_seconds = settings.jwt_access_ttl_minutes * 60
    now = datetime.now(UTC)
    payload: dict[str, object] = {
        "sub": str(user_id),
        "iat": int(now.timestamp()),
        "exp": int((now + timedelta(seconds=ttl_seconds)).timestamp()),
    }
    if business_id is not None:
        payload["bid"] = str(business_id)
    token = jwt.encode(payload, settings.jwt_secret, algorithm="HS256")
    return token, ttl_seconds


def decode_access_token(token: str) -> AccessTokenClaims:
    """Verifikasi JWT access token. Mengangkat jwt.PyJWTError jika tidak valid/kedaluwarsa."""
    settings = get_settings()
    payload = jwt.decode(
        token,
        settings.jwt_secret,
        algorithms=["HS256"],
        options={"require": ["sub", "exp", "iat"]},
    )
    bid_raw = payload.get("bid")
    return AccessTokenClaims(
        user_id=UUID(str(payload["sub"])),
        business_id=UUID(str(bid_raw)) if bid_raw else None,
        exp=datetime.fromtimestamp(int(payload["exp"]), tz=UTC),
    )


def generate_refresh_token() -> tuple[str, str]:
    """Kembalikan (raw_token, sha256_hex_hash). Hanya hash yang disimpan di DB."""
    raw = secrets.token_urlsafe(48)
    return raw, hash_refresh_token(raw)


def hash_refresh_token(raw_token: str) -> str:
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()
