"""audit_logs: aksi sensitif tercatat, append-only, IP terpotong, tanpa data pribadi."""

import json
import uuid

import pytest
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.core.db import plain_session
from tests.integration.helpers import CONSENTS, PASSWORD, new_email, signup
from tests.integration.test_tahap5 import seed_days

pytestmark = pytest.mark.integration


def _rows(owner, **where):
    clause = " AND ".join(f"{k} = :{k}" for k in where) or "true"
    with owner.begin() as c:
        return (
            c.execute(text(f"SELECT * FROM audit_logs WHERE {clause} ORDER BY created_at"), where)
            .mappings()
            .all()
        )


async def test_alur_akun_tercatat_tanpa_data_pribadi(client, owner):
    email = new_email()
    r = await client.post(
        "/api/v1/auth/register", json={"email": email, "password": PASSWORD, "consents": CONSENTS}
    )
    uid = uuid.UUID(r.json()["user_id"])
    assert (
        await client.post("/api/v1/auth/login", json={"email": email, "password": "salah-salah-1"})
    ).status_code == 401
    ok = await client.post("/api/v1/auth/login", json={"email": email, "password": PASSWORD})
    h = {"Authorization": f"Bearer {ok.json()['access_token']}"}
    await client.put(
        "/api/v1/me/consents",
        headers=h,
        json={"type": "ai_processing", "version": "1.0", "granted": False},
    )
    await client.post("/api/v1/me/export", headers=h)

    actions = [r["action"] for r in _rows(owner, user_id=uid)]
    assert actions == [
        "auth.register",
        "auth.login_failed",
        "auth.login",
        "consent.update",
        "account.export_requested",
    ]
    consent = [r for r in _rows(owner, user_id=uid) if r["action"] == "consent.update"][0]
    assert consent["meta"] == {"type": "ai_processing", "version": "1.0", "granted": False}

    everything = json.dumps([dict(r) for r in _rows(owner, user_id=uid)], default=str)
    assert email not in everything and PASSWORD not in everything
    assert "access_token" not in everything
    ips = [r["ip"] for r in _rows(owner, user_id=uid)]
    assert all(ip and ip.endswith("/24") and ip.split(".")[3].startswith("0/") for ip in ips)


async def test_login_gagal_akun_tak_dikenal_dan_terkunci(client, owner):
    before = len(_rows(owner, action="auth.login_failed"))
    await client.post(
        "/api/v1/auth/login", json={"email": new_email(), "password": "apa-saja-1234"}
    )
    rows = _rows(owner, action="auth.login_failed")
    assert len(rows) == before + 1
    assert rows[-1]["user_id"] is None and rows[-1]["meta"] == {"reason": "unknown_account"}

    s = await signup(client)
    for _ in range(5):
        await client.post(
            "/api/v1/auth/login", json={"email": s.email, "password": "salah-salah-1"}
        )
    locked = await client.post("/api/v1/auth/login", json={"email": s.email, "password": PASSWORD})
    assert locked.status_code == 429
    with owner.begin() as c:
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": s.email}).scalar_one()
    actions = [r["action"] for r in _rows(owner, user_id=uid)]
    assert actions.count("auth.login_failed") == 5 and actions[-1] == "auth.login_locked"


async def test_audit_ekspor_unduh_dan_bank_pack(client, owner):
    s = await signup(client)
    seed_days(owner, s.business_id, 3)
    job = (await client.post("/api/v1/me/export", headers=s.headers)).json()["job_id"]
    await client.get(f"/api/v1/jobs/{job}/download", headers=s.headers)
    today = (await client.get("/api/v1/reports/balance-sheet", headers=s.headers)).json()["as_of"]
    await client.get(f"/api/v1/reports/bank-pack?from={today}&to={today}", headers=s.headers)
    with owner.begin() as c:
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": s.email}).scalar_one()
    rows = {r["action"]: r for r in _rows(owner, user_id=uid)}
    assert rows["account.export_downloaded"]["entity_id"] == job
    assert rows["bank_pack.read"]["meta"]["from"] == today
    assert str(rows["bank_pack.read"]["business_id"]) == s.business_id


async def test_audit_append_only_untuk_role_aplikasi(client):
    await signup(client)
    async with plain_session() as s:
        assert (await s.execute(text("SELECT count(*) FROM audit_logs"))).scalar_one() > 0
    for statement in (
        "UPDATE audit_logs SET action = 'x'",
        "DELETE FROM audit_logs",
        "TRUNCATE audit_logs",
    ):
        with pytest.raises(DBAPIError, match="permission denied"):
            async with plain_session() as s:
                await s.execute(text(statement))


async def test_hapus_akun_menyisakan_jejak_audit_tanpa_tautan_ke_pengguna(client, owner):
    s = await signup(client)
    with owner.begin() as c:
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": s.email}).scalar_one()
    ok = await client.request(
        "DELETE", "/api/v1/me", json={"password": PASSWORD}, headers=s.headers
    )
    assert ok.status_code == 202
    with owner.begin() as c:
        assert (
            c.execute(text("SELECT count(*) FROM users WHERE id = :u"), {"u": uid}).scalar_one()
            == 0
        )
        rows = c.execute(
            text(
                "SELECT user_id, action FROM audit_logs WHERE business_id = :b ORDER BY created_at"
            ),
            {"b": s.business_id},
        ).all()
    actions = [r.action for r in rows]
    assert "account.delete_requested" in actions and actions[-1] == "account.deleted"
    assert all(r.user_id is None for r in rows)  # tak lagi menunjuk ke orang itu
