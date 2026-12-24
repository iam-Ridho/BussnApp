"""Laporan dan diagnosis Tahap 3 lewat HTTP terhadap PostgreSQL sungguhan (RLS aktif)."""

import uuid
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import text

from app.ai_gateway import gateway
from app.core.errors import AppError
from tests.integration.helpers import CONSENTS, PASSWORD, new_email, signup, tx_payload

pytestmark = pytest.mark.integration


def _today():
    return datetime.now(ZoneInfo("Asia/Makassar")).date()


async def _post(client, s, **kw):
    r = await client.post("/api/v1/transactions", json=tx_payload(**kw), headers=s.headers)
    assert r.status_code == 201, r.text


async def _seed_three_days(client, s):
    today = _today()
    for back in (2, 1, 0):
        day = (today - timedelta(days=back)).isoformat()
        await _post(client, s, type="sale", amount=1_000_000, occurred_on=day, tag="usaha")
        await _post(
            client, s, type="expense", amount=400_000, occurred_on=day,
            category_code="bahan_baku", tag="usaha",
        )
        await _post(
            client, s, type="expense", amount=100_000, occurred_on=day,
            category_code="sewa", tag="usaha",
        )
    return today


async def test_usaha_baru_memberi_diagnosis_awal_dan_laporan_nol(client):
    s = await signup(client)
    await client.put(
        "/api/v1/business/setup",
        json={"saldo_kas_awal": 1_000_000, "modal_awal": 1_000_000, "assets": [], "debts": []},
        headers=s.headers,
    )
    d = (await client.get("/api/v1/diagnosis", headers=s.headers)).json()
    assert d["diagnosis_awal"] is True and d["hari_data"] == 0 and d["is_provisional"] is True
    assert d["n_ind"] == 2 and d["breakeven"] is None
    assert [i["code"] for i in d["indicators"]] == ["P", "C", "G", "E", "D", "B", "A"]

    today = _today().isoformat()
    pl = (
        await client.get(
            f"/api/v1/reports/profit-loss?from={today}&to={today}", headers=s.headers
        )
    ).json()
    assert pl["omzet"] == 0 and pl["gm"] is None
    bs = (await client.get("/api/v1/reports/balance-sheet", headers=s.headers)).json()
    assert bs["aset"]["kas"] == 1_000_000 and bs["modal"] == 1_000_000


async def test_laporan_dan_diagnosis_dari_transaksi_nyata(client, owner):
    s = await signup(client)
    await client.put(
        "/api/v1/business/setup",
        json={"saldo_kas_awal": 1_000_000, "modal_awal": 1_000_000, "assets": [], "debts": []},
        headers=s.headers,
    )
    today = await _seed_three_days(client, s)
    start = (today - timedelta(days=2)).isoformat()
    end = today.isoformat()

    rng = f"from={start}&to={end}"
    pl = (await client.get(f"/api/v1/reports/profit-loss?{rng}", headers=s.headers)).json()
    assert (pl["omzet"], pl["hpp"], pl["laba_kotor"]) == (3_000_000, 1_200_000, 1_800_000)
    assert pl["opex_by_category"] == {"sewa": 300_000} and pl["laba_operasional"] == 1_500_000
    assert pl["hpp_method"] == "pembelian" and pl["gm"].startswith("0.6")

    cf = (await client.get(f"/api/v1/reports/cash-flow?{rng}", headers=s.headers)).json()
    assert cf["kas_masuk"] == 3_000_000 and cf["kas_keluar"] == 1_500_000
    assert cf["saldo_akhir"] == 2_500_000 and cf["burn_bulanan"] == 15_000_000
    assert cf["runway_bulan"] is not None and cf["runway_bulan"].startswith("0.2")

    tr = (await client.get("/api/v1/reports/trends?range=30d", headers=s.headers)).json()
    assert tr["granularity"] == "daily" and len(tr["series"]) == 30
    assert tr["series"][-1]["omzet"] == 1_000_000

    d1 = (await client.get("/api/v1/diagnosis", headers=s.headers)).json()
    assert d1["hari_data"] == 3 and d1["diagnosis_awal"] is False
    assert d1["confidence"]["level"] == "Rendah" and "3 hari data" in d1["confidence"]["label"]
    assert d1["breakeven"]["dapat_dihitung"] is True

    # Panggilan kedua dengan data_version sama dilayani dari score_runs: hasil identik
    d2 = (await client.get("/api/v1/diagnosis", headers=s.headers)).json()
    assert d1 == d2
    with owner.begin() as c:
        n = c.execute(
            text("SELECT count(*) FROM score_runs WHERE business_id = :b"), {"b": s.business_id}
        ).scalar_one()
    assert n == 1

    # Transaksi baru menaikkan data_version -> run baru
    await _post(client, s, type="sale", amount=500_000, occurred_on=end, tag="usaha")
    d3 = (await client.get("/api/v1/diagnosis", headers=s.headers)).json()
    assert d3["data_version"] > d1["data_version"]
    with owner.begin() as c:
        n = c.execute(
            text("SELECT count(*) FROM score_runs WHERE business_id = :b"), {"b": s.business_id}
        ).scalar_one()
    assert n == 2

    # Skor sementara belum masuk riwayat bulanan
    h = (await client.get("/api/v1/diagnosis/history?months=12", headers=s.headers)).json()
    assert h["snapshots"] == []


async def test_laporan_tidak_bocor_antar_usaha(client):
    a = await signup(client)
    b = await signup(client)
    today = await _seed_three_days(client, a)
    rng = f"from={(today - timedelta(days=2)).isoformat()}&to={today.isoformat()}"
    pl_b = (await client.get(f"/api/v1/reports/profit-loss?{rng}", headers=b.headers)).json()
    assert pl_b["omzet"] == 0 and pl_b["opex_total"] == 0


async def test_validasi_parameter_laporan(client):
    s = await signup(client)
    r = await client.get(
        "/api/v1/reports/profit-loss?from=2026-11-30&to=2026-11-01", headers=s.headers
    )
    assert r.status_code == 422 and r.json()["error"]["code"] == "VALIDATION_ERROR"
    r = await client.get("/api/v1/reports/trends?range=2y", headers=s.headers)
    assert r.status_code == 422
    r = await client.get("/api/v1/reports/profit-loss?from=2026-11-01&to=2026-11-30")
    assert r.status_code == 401


async def test_laporan_tanpa_profil_usaha_ditolak_jelas(client):
    s = await signup(client, with_business=False)
    r = await client.get("/api/v1/diagnosis", headers=s.headers)
    assert r.status_code in (403, 404)
    assert "error" in r.json()


async def test_gateway_persetujuan_ai_dan_batas_harian(client, owner):
    s = await signup(client)
    with owner.begin() as c:
        uid0 = c.execute(
            text("SELECT id FROM users WHERE email = :e"), {"e": s.email}
        ).scalar_one()
    await gateway.ensure_ai_consent(uuid.UUID(str(uid0)))  # setuju -> lolos

    # Pengguna yang menolak ai_processing -> AI_CONSENT_REQUIRED
    email = new_email()
    consents = [{**c, "granted": c["type"] != "ai_processing"} for c in CONSENTS]
    r = await client.post(
        "/api/v1/auth/register", json={"email": email, "password": PASSWORD, "consents": consents}
    )
    assert r.status_code == 201, r.text
    with owner.begin() as c:
        uid = c.execute(text("SELECT id FROM users WHERE email = :e"), {"e": email}).scalar_one()
    with pytest.raises(AppError) as exc:
        await gateway.ensure_ai_consent(uuid.UUID(str(uid)))
    assert exc.value.code == "AI_CONSENT_REQUIRED"


async def test_gateway_batas_30_chat_per_hari(client, owner):
    from app.core.db import tenant_session

    s = await signup(client)
    bid = uuid.UUID(s.business_id)
    async with tenant_session(bid) as sess:
        await gateway.check_daily_limit(sess, "consult")  # 0 pemakaian -> lolos
    with owner.begin() as c:
        for _ in range(gateway.CHAT_DAILY_LIMIT):
            c.execute(
                text(
                    "INSERT INTO ai_events (business_id, task, provider, model, prompt_version, "
                    "status) VALUES (:b, 'consult', 'mock', 'mock', 'v1', 'ok')"
                ),
                {"b": bid},
            )
    async with tenant_session(bid) as sess:
        with pytest.raises(AppError) as exc:
            await gateway.check_daily_limit(sess, "consult")
    assert exc.value.code == "AI_RATE_LIMIT" and exc.value.status_code == 429

