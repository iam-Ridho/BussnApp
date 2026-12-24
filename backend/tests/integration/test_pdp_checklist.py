"""Daftar periksa UU PDP 10 item (PRD 8.2, K6). Nama tes memuat ID `pdp_NN` agar laporan gate
dapat memetakan hasilnya per item. PDP-05 (TLS 1.3) hanya dapat dibuktikan sebagian di sini:
header HSTS dan contoh konfigurasi; pemindaian TLS dilakukan di staging."""

import json
import logging
import uuid
from datetime import UTC, datetime, timedelta
from pathlib import Path

import pytest
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.ai_gateway.providers import MockProvider
from app.core.config import get_settings
from app.core.db import plain_session
from app.core.storage import get_storage
from app.services import retention
from tests.integration.helpers import CONSENTS, PASSWORD, new_email, signup
from tests.integration.test_tahap5 import _confirm, _login_fresh, _scan, seed_days

pytestmark = pytest.mark.integration

NO_AI = [{**c, "granted": c["type"] != "ai_processing"} for c in CONSENTS]


async def test_pdp_01_persetujuan_terpisah_dan_eksplisit(client, owner):
    only_ai = [c for c in CONSENTS if c["type"] == "ai_processing"]
    r = await client.post(
        "/api/v1/auth/register",
        json={"email": new_email(), "password": PASSWORD, "consents": only_ai},
    )
    assert r.status_code == 422 and r.json()["error"]["code"] == "CONSENT_REQUIRED"
    refused = [{**c, "granted": c["type"] != "financial_processing"} for c in CONSENTS]
    r = await client.post(
        "/api/v1/auth/register",
        json={"email": new_email(), "password": PASSWORD, "consents": refused},
    )
    assert r.status_code == 422  # keuangan wajib; tidak ada centang otomatis

    email = new_email()
    r = await client.post(
        "/api/v1/auth/register", json={"email": email, "password": PASSWORD, "consents": NO_AI}
    )
    assert r.status_code == 201
    with owner.begin() as c:
        rows = c.execute(
            text("SELECT type, granted FROM consents WHERE user_id = :u"),
            {"u": r.json()["user_id"]},
        ).all()
    assert sorted((x.type, x.granted) for x in rows) == [
        ("ai_processing", False),
        ("financial_processing", True),
    ]  # dua baris terpisah


async def test_pdp_02_log_versi_persetujuan_append_only(client, owner):
    s = await signup(client)
    with owner.begin() as c:
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": s.email}).scalar_one()
        before = c.execute(
            text("SELECT id, granted FROM consents WHERE user_id = :u ORDER BY id"), {"u": uid}
        ).all()
    for granted, version in ((False, "1.0"), (True, "1.1")):
        r = await client.put(
            "/api/v1/me/consents",
            headers=s.headers,
            json={"type": "ai_processing", "version": version, "granted": granted},
        )
        assert r.status_code == 200
    with owner.begin() as c:
        after = c.execute(
            text(
                "SELECT id, granted, version FROM consents WHERE user_id = :u "
                "ORDER BY created_at, id"
            ),
            {"u": uid},
        ).all()
    assert len(after) == len(before) + 2  # setiap perubahan menambah baris
    assert {r.id for r in before} <= {r.id for r in after}
    assert [r.version for r in after][-2:] == ["1.0", "1.1"]
    for statement in ("UPDATE consents SET granted = false", "DELETE FROM consents"):
        with pytest.raises(DBAPIError, match="permission denied"):
            async with plain_session() as sess:
                await sess.execute(text(statement))


async def test_pdp_03_cabut_izin_ai_kapan_saja(client, owner):
    s = await signup(client)
    seed_days(owner, s.business_id, 4)
    ok = await client.post(
        "/api/v1/ai/consult", json={"question": "Berapa omzet saya?"}, headers=s.headers
    )
    assert ok.status_code == 200
    await client.put(
        "/api/v1/me/consents",
        headers=s.headers,
        json={"type": "ai_processing", "version": "1.0", "granted": False},
    )
    denied = await client.post(
        "/api/v1/ai/consult", json={"question": "Berapa omzet saya?"}, headers=s.headers
    )
    assert denied.status_code == 403 and denied.json()["error"]["code"] == "AI_CONSENT_REQUIRED"
    today = datetime.now(UTC).date()
    nar = (
        await client.post(
            "/api/v1/ai/narrative",
            headers=s.headers,
            json={"period": {"start": str(today - timedelta(days=3)), "end": str(today)}},
        )
    ).json()
    assert nar["fallback_used"] and nar["fallback_reason"] == "AI_CONSENT_REQUIRED"
    plan = (await client.post("/api/v1/action-plan/generate", headers=s.headers)).json()
    assert plan["fallback_reason"] == "AI_CONSENT_REQUIRED"
    # laporan dan skor tetap berjalan tanpa AI
    assert (await client.get("/api/v1/diagnosis", headers=s.headers)).status_code == 200
    await client.put(
        "/api/v1/me/consents",
        headers=s.headers,
        json={"type": "ai_processing", "version": "1.0", "granted": True},
    )
    assert (
        await client.post(
            "/api/v1/ai/consult", json={"question": "Berapa omzet saya?"}, headers=s.headers
        )
    ).status_code == 200


async def test_pdp_04_minimisasi_pii_ke_ai_event_dan_log(client, owner, monkeypatch, caplog):
    seen: list[dict] = []

    class Capture(MockProvider):
        async def generate(self, task, payload, system_prompt, *, repair=None):
            seen.append(payload)
            return await super().generate(task, payload, system_prompt, repair=repair)

    monkeypatch.setattr("app.api.ai.get_provider", lambda name: Capture())
    caplog.set_level(logging.DEBUG)
    s = await signup(client)
    seed_days(owner, s.business_id, 4)
    question = "Email saya budi@contoh.id, rekening 1234567890123, WA 0812-3456-7890. Berapa omzet?"
    r = await client.post("/api/v1/ai/consult", json={"question": question}, headers=s.headers)
    assert r.status_code == 200
    sent = json.dumps(seen[-1], ensure_ascii=False)
    assert "budi@contoh.id" not in sent and "1234567890123" not in sent and "0812" not in sent
    assert "[email]" in sent and "[nomor]" in sent
    assert s.email not in sent and "nama_usaha" not in sent  # tanpa identitas usaha

    with owner.begin() as c:
        events = (
            c.execute(text("SELECT * FROM ai_events WHERE business_id = :b"), {"b": s.business_id})
            .mappings()
            .all()
        )
        chat = (
            c.execute(
                text("SELECT content FROM chat_messages WHERE business_id = :b"),
                {"b": s.business_id},
            )
            .scalars()
            .all()
        )
    blob = json.dumps([dict(e) for e in events], default=str)
    assert events and "budi" not in blob and "omzet" not in blob.lower()
    assert all(len(e["prompt_hash"] or "") in (0, 64) for e in events)  # hash, bukan isi
    assert all(c.startswith("enc:v1:") for c in chat)  # teks asli hanya di riwayat terenkripsi
    log_text = caplog.text
    for secret in (s.email, PASSWORD, "budi@contoh.id", "1234567890123"):
        assert secret not in log_text


async def test_pdp_05_tls_header_dan_konfigurasi(client):
    r = await client.get("/api/v1/health")
    assert "max-age=31536000" in r.headers["strict-transport-security"]
    conf = (Path(__file__).resolve().parents[2] / "deploy" / "nginx-tls.conf.example").read_text()
    assert "ssl_protocols TLSv1.3;" in conf


async def test_pdp_06_enkripsi_saat_disimpan(client, owner):
    s = await signup(client)
    rid, raw = await _scan(client, s)
    await client.post(
        "/api/v1/ai/consult", json={"question": "Berapa omzet saya?"}, headers=s.headers
    )
    csv = "tanggal,keterangan,debit,kredit\n2026-11-01,BELI RAHASIA,50000,\n"
    imp = await client.post(
        "/api/v1/imports/bank-csv",
        headers=s.headers,
        files={"file": ("m.csv", csv.encode(), "text/csv")},
    )
    with owner.begin() as c:
        ocr = c.execute(
            text("SELECT ocr_json, image_key FROM receipts WHERE id = :i"), {"i": rid}
        ).one()
        desc = c.execute(
            text("SELECT description FROM import_rows WHERE import_id = :i"),
            {"i": imp.json()["import_id"]},
        ).scalar_one()
        chat = (
            c.execute(
                text("SELECT content FROM chat_messages WHERE business_id = :b"),
                {"b": s.business_id},
            )
            .scalars()
            .all()
        )
    assert set(ocr.ocr_json) == {"enc"} and desc.startswith("enc:v1:")
    assert chat and all(x.startswith("enc:v1:") for x in chat)
    stored = get_storage().get(ocr.image_key)
    assert raw not in stored and len(stored) == len(raw) + 12 + 16  # nonce + tag GCM
    assert get_settings().data_encryption_key  # kunci dari lingkungan, bukan dari kode


async def test_pdp_07_hapus_foto_struk_30_hari(client, owner):
    s = await signup(client)
    rid, _ = await _scan(client, s)
    await _confirm(client, s, rid)
    with owner.begin() as c:
        key = c.execute(
            text("SELECT image_key FROM receipts WHERE id = :i"), {"i": rid}
        ).scalar_one()
        c.execute(
            text(
                "UPDATE receipts SET confirmed_at = now() - interval '30 days 1 minute' "
                "WHERE id = :i"
            ),
            {"i": rid},
        )
    assert get_storage().exists(key)
    assert await retention.purge_receipt_images(uuid.UUID(s.business_id)) == 1
    assert not get_storage().exists(key)
    with owner.begin() as c:
        assert (
            c.execute(
                text("SELECT image_deleted_at FROM receipts WHERE id = :i"), {"i": rid}
            ).scalar_one()
            is not None
        )


async def test_pdp_08_hapus_chat_90_hari(client, owner):
    s = await signup(client)
    with owner.begin() as c:
        for days in (91, 89):
            c.execute(
                text(
                    "INSERT INTO chat_messages (business_id, role, content, created_at) "
                    "VALUES (:b, 'user', 'x', now() - make_interval(days => :d))"
                ),
                {"b": s.business_id, "d": days},
            )
    assert await retention.purge_chat(uuid.UUID(s.business_id)) == 1
    with owner.begin() as c:
        left = c.execute(
            text("SELECT count(*) FROM chat_messages WHERE business_id = :b"), {"b": s.business_id}
        ).scalar_one()
    assert left == 1


async def test_pdp_09_ekspor_data_pengguna_sesuai_isi_akun(client, owner):
    s = await signup(client)
    seed_days(owner, s.business_id, 4)
    job = (await client.post("/api/v1/me/export", headers=s.headers)).json()["job_id"]
    meta = (await client.get(f"/api/v1/jobs/{job}", headers=s.headers)).json()
    assert meta["status"] == "done" and meta["download_url"]
    doc = (await client.get(meta["download_url"], headers=s.headers)).json()
    with owner.begin() as c:
        n = c.execute(
            text("SELECT count(*) FROM transactions WHERE business_id = :b"), {"b": s.business_id}
        ).scalar_one()
    assert len(doc["transaksi"]) == n == 12 and doc["pengguna"]["email"] == s.email


async def test_pdp_10_hapus_akun_dan_semua_data_termasuk_baris_deleted_at(client, owner):
    s = await signup(client)
    seed_days(owner, s.business_id, 2)
    rid, _ = await _scan(client, s)
    await _confirm(client, s, rid)
    tx = (await client.get("/api/v1/transactions", headers=s.headers)).json()
    first = (tx["items"] if isinstance(tx, dict) else tx)[0]["id"]
    assert (
        await client.delete(f"/api/v1/transactions/{first}", headers=s.headers)
    ).status_code in (200, 204)
    with owner.begin() as c:
        soft = c.execute(
            text(
                "SELECT count(*) FROM transactions WHERE business_id = :b "
                "AND deleted_at IS NOT NULL"
            ),
            {"b": s.business_id},
        ).scalar_one()
        key = c.execute(
            text("SELECT image_key FROM receipts WHERE id = :i"), {"i": rid}
        ).scalar_one()
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": s.email}).scalar_one()
    assert soft == 1 and get_storage().exists(key)
    wrong = await client.request(
        "DELETE", "/api/v1/me", json={"password": "bukan-sandi-1"}, headers=s.headers
    )
    assert wrong.status_code == 403  # konfirmasi kata sandi wajib
    ok = await client.request(
        "DELETE", "/api/v1/me", json={"password": PASSWORD}, headers=s.headers
    )
    assert ok.status_code == 202
    with owner.begin() as c:
        for table, col in (
            ("transactions", "business_id"),
            ("receipts", "business_id"),
            ("accounts", "business_id"),
            ("businesses", "id"),
        ):
            v = s.business_id
            assert (
                c.execute(
                    text(f"SELECT count(*) FROM {table} WHERE {col} = :v"), {"v": v}
                ).scalar_one()
                == 0
            ), table
        assert (
            c.execute(text("SELECT count(*) FROM users WHERE id = :u"), {"u": uid}).scalar_one()
            == 0
        )
        assert (
            c.execute(
                text("SELECT count(*) FROM consents WHERE user_id = :u"), {"u": uid}
            ).scalar_one()
            == 0
        )
    assert not get_storage().exists(key)


async def test_pdp_login_ulang_setelah_hapus_akun_tidak_mungkin(client):
    email, h, _ = await _login_fresh(client, NO_AI)
    ok = await client.request("DELETE", "/api/v1/me", json={"password": PASSWORD}, headers=h)
    assert ok.status_code == 202
    login = await client.post("/api/v1/auth/login", json={"email": email, "password": PASSWORD})
    assert login.status_code == 401
