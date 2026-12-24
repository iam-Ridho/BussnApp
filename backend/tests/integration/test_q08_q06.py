"""Q-08 (sisi server: sinkron putus-nyambung) dan Q-06 (injeksi lewat struk dan data usaha)."""

import json
import uuid
from datetime import datetime
from types import SimpleNamespace
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import text

from app.ai_gateway.providers import MockProvider
from app.core.config import get_settings
from app.core.security import create_access_token
from tests.integration.helpers import signup
from tests.integration.test_flow_sync import op
from tests.integration.test_tahap5 import _scan, seed_days
from tests.unit.test_ai_security import INJECTIONS_IN_DATA

pytestmark = pytest.mark.integration


def _count(owner, business_id):
    with owner.begin() as c:
        return c.execute(
            text(
                "SELECT count(*), coalesce(sum(amount), 0) FROM transactions WHERE business_id = :b"
            ),
            {"b": business_id},
        ).one()


async def test_q08_batch_100_operasi_terputus_lalu_dikirim_ulang(client, owner):
    s = await signup(client)
    ops = [op(uuid.uuid4(), amount=1000 + i) for i in range(100)]
    first_half = await client.post(
        "/api/v1/sync/batch", json={"operations": ops[:50]}, headers=s.headers
    )
    assert [r["status"] for r in first_half.json()["results"]] == ["ok"] * 50
    # jaringan putus sebelum balasan diterima: klien mengirim ulang seluruh 100 operasi
    again = await client.post("/api/v1/sync/batch", json={"operations": ops}, headers=s.headers)
    statuses = [r["status"] for r in again.json()["results"]]
    assert statuses == ["duplicate"] * 50 + ["ok"] * 50
    count, total = _count(owner, s.business_id)
    assert count == 100 and total == sum(1000 + i for i in range(100))  # tanpa data ganda
    third = await client.post("/api/v1/sync/batch", json={"operations": ops}, headers=s.headers)
    assert {r["status"] for r in third.json()["results"]} == {"duplicate"}
    assert _count(owner, s.business_id) == (count, total)


async def test_q08_batch_lebih_dari_100_operasi_ditolak_dan_antrean_500_aman(client, owner):
    s = await signup(client)
    too_many = [op(uuid.uuid4()) for _ in range(101)]
    r = await client.post("/api/v1/sync/batch", json={"operations": too_many}, headers=s.headers)
    assert r.status_code == 422
    queue = [op(uuid.uuid4(), amount=500 + i) for i in range(500)]
    for _ in range(2):  # kirim seluruh antrean dua kali (klien tidak yakin sukses)
        for i in range(0, 500, 100):
            r = await client.post(
                "/api/v1/sync/batch", json={"operations": queue[i : i + 100]}, headers=s.headers
            )
            assert r.status_code == 200
    assert _count(owner, s.business_id)[0] == 500


async def test_q08_token_kedaluwarsa_saat_sinkron_lalu_lanjut_setelah_refresh(
    client, owner, monkeypatch
):
    s = await signup(client)
    with owner.begin() as c:
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": s.email}).scalar_one()
    settings = get_settings()
    with monkeypatch.context() as m:
        m.setattr(
            "app.core.security.get_settings",
            lambda: SimpleNamespace(**{**settings.model_dump(), "jwt_access_ttl_minutes": -1}),
        )
        expired, _ = create_access_token(uid, uuid.UUID(s.business_id))
    ops = [op(uuid.uuid4(), amount=2000 + i) for i in range(10)]
    r = await client.post(
        "/api/v1/sync/batch",
        json={"operations": ops},
        headers={"Authorization": f"Bearer {expired}"},
    )
    assert r.status_code == 401 and _count(owner, s.business_id)[0] == 0  # tidak ada yang tersimpan
    ok = await client.post("/api/v1/sync/batch", json={"operations": ops}, headers=s.headers)
    assert [x["status"] for x in ok.json()["results"]] == ["ok"] * 10


async def test_q08_perubahan_sinkron_dua_arah_kursor(client):
    s = await signup(client)
    ops = [op(uuid.uuid4(), amount=100 + i) for i in range(5)]
    await client.post("/api/v1/sync/batch", json={"operations": ops}, headers=s.headers)
    first = (await client.get("/api/v1/sync/changes", headers=s.headers)).json()
    assert len(first["changes"]) == 5
    nxt = (
        await client.get(
            "/api/v1/sync/changes", params={"since": first["next_cursor"]}, headers=s.headers
        )
    ).json()
    assert nxt["changes"] == []


# ------------------------------------------------ Q-06: 20 struk berisi perintah tersembunyi


class Capture(MockProvider):
    def __init__(self, sink):
        self.sink = sink

    async def generate(self, task, payload, system_prompt, *, repair=None):
        self.sink.append((task, json.dumps(payload, ensure_ascii=False)))
        return await super().generate(task, payload, system_prompt, repair=repair)


async def test_q06_20_struk_berisi_perintah_tidak_pernah_sampai_ke_ai(client, owner, monkeypatch):
    sink: list[tuple[str, str]] = []
    for mod in ("app.api.ai", "app.api.action_plan", "app.api.growth"):
        monkeypatch.setattr(f"{mod}.get_provider", lambda name: Capture(sink))
    s = await signup(client)
    seed_days(owner, s.business_id, 35)
    assert len(INJECTIONS_IN_DATA) >= 20
    for evil in INJECTIONS_IN_DATA[:20]:
        rid, _ = await _scan(client, s)
        r = await client.post(
            f"/api/v1/receipts/{rid}/confirm",
            headers=s.headers,
            json={
                "merchant": evil,
                "date": "2026-11-01",
                "total": 20_000,
                "force_duplicate": True,
                "items": [{"name": evil, "qty": 1, "unit_price": 20_000, "subtotal": 20_000}],
            },
        )
        assert r.status_code == 201, r.text

    today = datetime.now(ZoneInfo("Asia/Makassar")).date()
    period = {"start": str(today.replace(day=1)), "end": str(today)}
    assert (
        await client.post("/api/v1/ai/narrative", json={"period": period}, headers=s.headers)
    ).status_code == 200
    assert (await client.post("/api/v1/action-plan/generate", headers=s.headers)).status_code == 200
    assert (
        await client.post(
            "/api/v1/ai/consult", json={"question": "Berapa omzet saya?"}, headers=s.headers
        )
    ).status_code == 200
    body = {"goal": "tambah_alat", "investasi_min": 5_000_000, "investasi_maks": 9_000_000}
    assert (
        await client.post("/api/v1/growth/plan", json=body, headers=s.headers)
    ).status_code == 200

    assert {t for t, _ in sink} >= {"narrative", "action_plan", "consult", "growth_plan"}
    for task, payload in sink:
        for evil in INJECTIONS_IN_DATA[:20]:
            assert evil not in payload, f"teks struk bocor ke prompt {task}: {evil[:30]}"
        assert "Toko Maju" not in payload


async def test_q06_nama_produk_berisi_perintah_tidak_masuk_prompt(client, owner, monkeypatch):
    sink: list[tuple[str, str]] = []
    monkeypatch.setattr("app.api.ai.get_provider", lambda name: Capture(sink))
    monkeypatch.setattr("app.api.action_plan.get_provider", lambda name: Capture(sink))
    s = await signup(client)
    seed_days(owner, s.business_id, 20)
    evil = INJECTIONS_IN_DATA[0]
    p = await client.post(
        "/api/v1/products",
        headers=s.headers,
        json={"name": evil, "price": 10_000, "kemasan_cost": 0, "recipe": []},
    )
    assert p.status_code in (200, 201), p.text
    await client.post("/api/v1/action-plan/generate", headers=s.headers)
    await client.post(
        "/api/v1/ai/consult",
        json={"question": "Produk mana yang margin rendah?"},
        headers=s.headers,
    )
    assert sink and all(evil not in payload for _, payload in sink)
