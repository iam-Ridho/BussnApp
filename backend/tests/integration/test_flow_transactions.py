"""Alur usaha dan transaksi lewat HTTP pada endpoint yang sudah ada."""

import asyncio
import uuid

import pytest
from sqlalchemy import text

from tests.integration.helpers import signup, tx_payload

pytestmark = pytest.mark.integration


async def test_alur_lengkap_profil_setup_dan_transaksi(client):
    s = await signup(client)

    r = await client.put(
        "/api/v1/business/setup",
        json={"saldo_kas_awal": 500_000, "modal_awal": 1_000_000, "assets": [], "debts": []},
        headers=s.headers,
    )
    assert r.status_code == 200, r.text
    assert r.json()["setup_complete"] is True
    assert r.json()["diagnosis_awal"]["provisional"] is True

    payload = tx_payload(amount=25_000)
    r1 = await client.post("/api/v1/transactions", json=payload, headers=s.headers)
    assert r1.status_code == 201, r1.text
    r2 = await client.post("/api/v1/transactions", json=payload, headers=s.headers)
    assert r2.json()["transaction"]["id"] == r1.json()["transaction"]["id"]  # idempoten

    lst = (await client.get("/api/v1/transactions", headers=s.headers)).json()
    assert [t["amount"] for t in lst["items"]] == [25_000]


async def test_dua_pengguna_tidak_saling_melihat_atau_mengubah(client):
    a = await signup(client)
    b = await signup(client)
    ra = await client.post(
        "/api/v1/transactions", json=tx_payload(amount=11_000), headers=a.headers
    )
    tx_a = ra.json()["transaction"]["id"]
    await client.post("/api/v1/transactions", json=tx_payload(amount=22_000), headers=b.headers)

    items_a = (await client.get("/api/v1/transactions", headers=a.headers)).json()["items"]
    items_b = (await client.get("/api/v1/transactions", headers=b.headers)).json()["items"]
    assert [t["amount"] for t in items_a] == [11_000]
    assert [t["amount"] for t in items_b] == [22_000]

    # B tidak bisa mengubah atau menghapus transaksi milik A
    patch = await client.patch(
        f"/api/v1/transactions/{tx_a}", json={"amount": 1}, headers=b.headers
    )
    delete = await client.delete(f"/api/v1/transactions/{tx_a}", headers=b.headers)
    assert patch.status_code == 404 and delete.status_code == 404

    mine = (await client.get("/api/v1/business", headers=b.headers)).json()
    assert mine["business"]["id"] == b.business_id != a.business_id


async def test_pengguna_tanpa_usaha_ditolak_di_endpoint_usaha(client):
    s = await signup(client, with_business=False)
    r = await client.post("/api/v1/transactions", json=tx_payload(), headers=s.headers)
    assert r.status_code in (403, 404)
    assert r.json()["error"]["code"] in ("BUSINESS_NOT_FOUND", "BUSINESS_NOT_SETUP")


async def test_tanpa_token_semua_endpoint_usaha_ditolak(client):
    for method, path in [
        ("get", "/api/v1/transactions"),
        ("post", "/api/v1/transactions"),
        ("get", "/api/v1/business"),
        ("put", "/api/v1/business/setup"),
        ("get", "/api/v1/products"),
        ("get", "/api/v1/stock"),
        ("post", "/api/v1/sync/batch"),
    ]:
        r = await getattr(client, method)(path)
        assert r.status_code == 401, f"{method} {path} -> {r.status_code}"


async def test_dua_permintaan_pertama_bersamaan_membuat_satu_usaha(client):
    s = await signup(client, with_business=False)
    from tests.integration.helpers import PROFILE

    rs = await asyncio.gather(
        *[client.put("/api/v1/business/profile", json=PROFILE, headers=s.headers) for _ in range(3)]
    )
    assert all(r.status_code == 200 for r in rs), [r.status_code for r in rs]
    assert len({r.json()["id"] for r in rs}) == 1


async def test_client_uuid_sama_bersamaan_tidak_menggandakan_dan_tidak_500(client, owner):
    s = await signup(client)
    payload = tx_payload(amount=7_000)
    rs = await asyncio.gather(
        *[client.post("/api/v1/transactions", json=payload, headers=s.headers) for _ in range(5)]
    )
    assert all(r.status_code in (200, 201) for r in rs), [r.status_code for r in rs]
    assert len({r.json()["transaction"]["id"] for r in rs}) == 1
    with owner.begin() as c:
        n, total = c.execute(
            text("SELECT count(*), coalesce(sum(amount),0) FROM transactions WHERE business_id=:b"),
            {"b": uuid.UUID(s.business_id)},
        ).one()
        agg = c.execute(
            text("SELECT coalesce(sum(sales),0) FROM daily_aggregates WHERE business_id=:b"),
            {"b": uuid.UUID(s.business_id)},
        ).scalar_one()
    assert (n, total, agg) == (1, 7_000, 7_000)
