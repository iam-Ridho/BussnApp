"""Unit test untuk keamanan JWT, amplop galat, dan validasi auth/setup.

Kunci akun (lockout) kini disimpan di database dan diuji di tests/integration/test_auth_flow.py."""

from uuid import uuid4

import jwt
import pytest
from fastapi.testclient import TestClient

from app.core.config import get_settings
from app.core.security import (
    create_access_token,
    decode_access_token,
    generate_refresh_token,
    hash_password,
    hash_refresh_token,
    verify_password,
)
from app.main import app


def test_password_hash_dan_verifikasi():
    h = hash_password("rahasia123")
    assert h != "rahasia123"
    assert verify_password(h, "rahasia123") is True
    assert verify_password(h, "salah") is False
    assert verify_password("bukan-hash-valid", "rahasia123") is False


def test_access_token_roundtrip():
    uid = uuid4()
    bid = uuid4()
    token, ttl = create_access_token(uid, bid)
    assert ttl == get_settings().jwt_access_ttl_minutes * 60
    claims = decode_access_token(token)
    assert claims.user_id == uid
    assert claims.business_id == bid


def test_access_token_tanpa_business():
    uid = uuid4()
    token, _ = create_access_token(uid)
    claims = decode_access_token(token)
    assert claims.user_id == uid
    assert claims.business_id is None


def test_access_token_rusak_ditolak():
    with pytest.raises(jwt.PyJWTError):
        decode_access_token("token.tidak.valid")


def test_refresh_token_hash_konsisten():
    raw, h = generate_refresh_token()
    assert raw != h
    assert hash_refresh_token(raw) == h


def test_register_wajib_consent_keuangan_dan_password_min_8():
    client = TestClient(app)

    # Password < 8 karakter -> 422 dengan amplop galat PRD 5.2
    res = client.post(
        "/api/v1/auth/register",
        json={
            "email": "baru@umkm.id",
            "password": "123",
            "consents": [{"type": "financial_processing", "version": "v1", "granted": True}],
        },
    )
    assert res.status_code == 422
    body = res.json()
    assert body["error"]["code"] == "VALIDATION_ERROR"

    # Consent financial_processing false -> 422 CONSENT_REQUIRED
    res2 = client.post(
        "/api/v1/auth/register",
        json={
            "email": "baru@umkm.id",
            "password": "password123",
            "consents": [{"type": "financial_processing", "version": "v1", "granted": False}],
        },
    )
    assert res2.status_code == 422
    assert res2.json()["error"]["code"] == "CONSENT_REQUIRED"


def test_endpoint_terproteksi_tanpa_token_401():
    client = TestClient(app)
    for path in ("/api/v1/me", "/api/v1/business"):
        res = client.get(path)
        assert res.status_code == 401
        assert res.json()["error"]["code"] == "UNAUTHORIZED"
