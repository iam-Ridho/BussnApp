"""Alur autentikasi lewat HTTP: pendaftaran, login, kunci akun, rotasi token refresh."""

import asyncio
from datetime import UTC, datetime, timedelta

import jwt
import pytest
from sqlalchemy import text

from app.core.config import get_settings
from app.core.security import hash_refresh_token
from tests.integration.helpers import CONSENTS, PASSWORD, new_email

pytestmark = pytest.mark.integration


async def register(client, email=None, consents=None):
    email = email or new_email()
    r = await client.post(
        "/api/v1/auth/register",
        json={"email": email, "password": PASSWORD, "consents": consents or CONSENTS},
    )
    return email, r


async def login(client, email, password=PASSWORD):
    return await client.post("/api/v1/auth/login", json={"email": email, "password": password})


async def tokens_of(client, email):
    r = await login(client, email)
    assert r.status_code == 200
    return r.json()


async def refresh(client, token):
    return await client.post("/api/v1/auth/refresh", json={"refresh_token": token})


def user_row(owner, email):
    with owner.begin() as c:
        return c.execute(
            text(
                "SELECT id, password_hash, failed_login_count, locked_until "
                "FROM users WHERE lower(email) = :e"
            ),
            {"e": email.lower()},
        ).one()


# ------------------------------------------------------------------ register / login
async def test_register_dan_login_berhasil(client, owner):
    email, r = await register(client)
    assert r.status_code == 201
    assert user_row(owner, email).password_hash.startswith("$argon2id$")
    body = (await login(client, email)).json()
    assert body["expires_in"] == get_settings().jwt_access_ttl_minutes * 60


async def test_email_sama_beda_huruf_ditolak_409(client):
    email, _ = await register(client)
    _, r = await register(client, email=email.upper())
    assert r.status_code == 409


async def test_sandi_salah_dan_email_asing_pesannya_sama(client):
    email, _ = await register(client)
    salah = await login(client, email, "sandi-salah")
    asing = await login(client, new_email())
    assert salah.status_code == asing.status_code == 401
    assert salah.json() == asing.json()


# ------------------------------------------------------------------ kunci akun
async def test_lima_kali_salah_mengunci_dan_sandi_benar_pun_ditolak(client, owner):
    email, _ = await register(client)
    for _ in range(5):
        assert (await login(client, email, "salah")).status_code == 401
    assert user_row(owner, email).locked_until is not None

    r = await login(client, email)
    assert r.status_code == 429
    assert r.json()["error"]["code"] == "ACCOUNT_LOCKED"
    assert 0 < int(r.headers["retry-after"]) <= 15 * 60


async def test_kunci_tersimpan_di_database_bukan_di_memori_proses(client, owner):
    """Dua worker atau restart server tidak boleh menghapus kunci."""
    email, _ = await register(client)
    for _ in range(5):
        await login(client, email, "salah")
    from app.api import auth as auth_module

    assert not any("tracker" in name.lower() for name in dir(auth_module))
    assert user_row(owner, email).locked_until > datetime.now(UTC)


async def test_login_berhasil_mereset_hitungan_dan_kunci_berakhir(client, owner):
    email, _ = await register(client)
    for _ in range(4):
        await login(client, email, "salah")
    assert user_row(owner, email).failed_login_count == 4
    assert (await login(client, email)).status_code == 200
    assert user_row(owner, email).failed_login_count == 0

    with owner.begin() as c:
        c.execute(
            text("UPDATE users SET locked_until = :t WHERE lower(email) = :e"),
            {"t": datetime.now(UTC) - timedelta(minutes=1), "e": email.lower()},
        )
    assert (await login(client, email)).status_code == 200


# ------------------------------------------------------------------ token akses
async def test_token_tanpa_klaim_wajib_ditolak_401_bukan_500(client):
    token = jwt.encode({"sub": "x"}, get_settings().jwt_secret, algorithm="HS256")
    r = await client.get("/api/v1/me", headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 401


# ------------------------------------------------------------------ rotasi refresh
async def test_refresh_merotasi_token(client, owner):
    email, _ = await register(client)
    first = await tokens_of(client, email)
    r = await refresh(client, first["refresh_token"])
    assert r.status_code == 200
    second = r.json()
    assert second["refresh_token"] != first["refresh_token"]
    with owner.begin() as c:
        revoked = c.execute(
            text("SELECT revoked_at FROM refresh_tokens WHERE token_hash = :h"),
            {"h": hash_refresh_token(first["refresh_token"])},
        ).scalar_one()
    assert revoked is not None
    # Token lama ditolak, token baru masih sah (pemakaian ulang segera = masa tenggang)
    assert (await refresh(client, first["refresh_token"])).status_code == 401
    assert (await refresh(client, second["refresh_token"])).status_code == 200


async def test_lima_refresh_bersamaan_dengan_satu_token_hanya_satu_lolos(client):
    email, _ = await register(client)
    tokens = await tokens_of(client, email)
    results = await asyncio.gather(*[refresh(client, tokens["refresh_token"]) for _ in range(5)])
    assert sorted(r.status_code for r in results) == [200, 401, 401, 401, 401]


async def test_pemakaian_ulang_lama_mencabut_semua_sesi(client, owner):
    email, _ = await register(client)
    a = await tokens_of(client, email)
    b = await tokens_of(client, email)
    a2 = (await refresh(client, a["refresh_token"])).json()
    with owner.begin() as c:
        c.execute(
            text("UPDATE refresh_tokens SET revoked_at = :t WHERE token_hash = :h"),
            {
                "t": datetime.now(UTC) - timedelta(minutes=1),
                "h": hash_refresh_token(a["refresh_token"]),
            },
        )
    assert (await refresh(client, a["refresh_token"])).status_code == 401
    assert (await refresh(client, a2["refresh_token"])).status_code == 401
    assert (await refresh(client, b["refresh_token"])).status_code == 401


async def test_refresh_kedaluwarsa_dan_akun_terhapus_ditolak(client, owner):
    email, _ = await register(client)
    t1 = await tokens_of(client, email)
    with owner.begin() as c:
        c.execute(
            text("UPDATE refresh_tokens SET expires_at = :t WHERE token_hash = :h"),
            {
                "t": datetime.now(UTC) - timedelta(seconds=1),
                "h": hash_refresh_token(t1["refresh_token"]),
            },
        )
    assert (await refresh(client, t1["refresh_token"])).status_code == 401

    t2 = await tokens_of(client, email)
    with owner.begin() as c:
        c.execute(
            text("UPDATE users SET deleted_at = now() WHERE lower(email) = :e"),
            {"e": email.lower()},
        )
    assert (await refresh(client, t2["refresh_token"])).status_code == 401


async def test_logout_mencabut_satu_sesi_dan_idempoten(client):
    email, _ = await register(client)
    a = await tokens_of(client, email)
    b = await tokens_of(client, email)
    for _ in range(2):
        r = await client.post("/api/v1/auth/logout", json={"refresh_token": a["refresh_token"]})
        assert r.status_code == 204
    assert (await refresh(client, a["refresh_token"])).status_code == 401
    assert (await refresh(client, b["refresh_token"])).status_code == 200
