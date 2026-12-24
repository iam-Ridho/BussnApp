"""daily_aggregates harus selalu sama dengan hitungan dari data mentah (transactions).

Laporan Tahap 3 membaca agregat ini. Tes ini memicu semua jalur penulisan yang ada dan
membandingkan hasilnya dengan penjumlahan langsung dari tabel transactions."""

import asyncio
import uuid

import pytest
from sqlalchemy import text

from tests.integration.helpers import signup, tx_payload

pytestmark = pytest.mark.integration

D1, D2 = "2026-11-10", "2026-11-11"


def raw_by_day(owner, bid):
    with owner.begin() as c:
        rows = c.execute(
            text(
                "SELECT occurred_on AS day, "
                " coalesce(sum(amount) FILTER (WHERE tag='usaha' AND type='sale'),0) AS sales, "
                " coalesce(sum(amount) FILTER (WHERE tag='usaha' "
                "   AND type IN ('sale','capital_in')),0) AS cash_in, "
                " coalesce(sum(amount) FILTER (WHERE tag='usaha' "
                "   AND type IN ('expense','asset_purchase','debt_payment')),0) AS cash_out, "
                " count(*) AS tx_count "
                "FROM transactions WHERE business_id=:b AND deleted_at IS NULL "
                "GROUP BY occurred_on"
            ),
            {"b": bid},
        ).all()
        cats = c.execute(
            text(
                "SELECT occurred_on AS day, category_code, sum(amount) AS total "
                "FROM transactions WHERE business_id=:b AND deleted_at IS NULL "
                " AND tag='usaha' AND type='expense' AND category_code IS NOT NULL "
                "GROUP BY occurred_on, category_code"
            ),
            {"b": bid},
        ).all()
    out = {
        r.day.isoformat(): {
            "sales": r.sales,
            "cash_in": r.cash_in,
            "cash_out": r.cash_out,
            "tx_count": r.tx_count,
            "cats": {},
        }
        for r in rows
    }
    for r in cats:
        out[r.day.isoformat()]["cats"][r.category_code] = int(r.total)
    return out


def agg_by_day(owner, bid):
    with owner.begin() as c:
        rows = c.execute(
            text(
                "SELECT day, sales, cash_in, cash_out, tx_count, expense_by_category AS cats "
                "FROM daily_aggregates WHERE business_id=:b"
            ),
            {"b": bid},
        ).all()
    out = {}
    for r in rows:
        cats = {k: int(v) for k, v in r.cats.items() if int(v) != 0}
        out[r.day.isoformat()] = {
            "sales": r.sales,
            "cash_in": r.cash_in,
            "cash_out": r.cash_out,
            "tx_count": r.tx_count,
            "cats": cats,
        }
    return out


def assert_reconciled(owner, bid):
    raw, agg = raw_by_day(owner, bid), agg_by_day(owner, bid)
    zero = {"sales": 0, "cash_in": 0, "cash_out": 0, "tx_count": 0, "cats": {}}
    for day in sorted(set(raw) | set(agg)):
        assert agg.get(day, zero) == raw.get(day, zero), f"hari {day} tidak cocok"


async def test_agregat_cocok_dengan_data_mentah_setelah_semua_jenis_operasi(client, owner):
    s = await signup(client)
    bid = uuid.UUID(s.business_id)
    h = s.headers

    async def post(**kw):
        r = await client.post("/api/v1/transactions", json=tx_payload(**kw), headers=h)
        assert r.status_code == 201, r.text
        return r.json()["transaction"]["id"]

    sale1 = await post(type="sale", amount=50_000, occurred_on=D1)
    exp1 = await post(type="expense", amount=20_000, category_code="bahan_baku", occurred_on=D1)
    exp2 = await post(type="expense", amount=9_000, category_code="sewa", occurred_on=D1)
    await post(type="capital_in", amount=100_000, occurred_on=D1)
    await post(type="asset_purchase", amount=30_000, occurred_on=D2)
    await post(type="debt_payment", amount=15_000, occurred_on=D2)
    await post(type="sale", amount=8_000, tag="pribadi", occurred_on=D2)
    assert_reconciled(owner, bid)

    # ubah nominal, kategori, tanggal, dan tag
    await client.patch(f"/api/v1/transactions/{sale1}", json={"amount": 60_000}, headers=h)
    await client.patch(
        f"/api/v1/transactions/{exp1}",
        json={"category_code": "transport", "occurred_on": D2},
        headers=h,
    )
    await client.patch(f"/api/v1/transactions/{exp2}", json={"tag": "pribadi"}, headers=h)
    assert_reconciled(owner, bid)

    # hapus, ubah tag massal, penjualan cepat, dan rekap harian
    await client.delete(f"/api/v1/transactions/{exp1}", headers=h)
    await client.post(
        "/api/v1/transactions/bulk-tag", json={"ids": [sale1], "tag": "pribadi"}, headers=h
    )
    await client.post(
        "/api/v1/sales/quick",
        json={"client_uuid": str(uuid.uuid4()), "amount": 12_000, "occurred_at": D1},
        headers=h,
    )
    await client.post(
        "/api/v1/sales/daily-recap", json={"recap_date": D2, "total": 40_000}, headers=h
    )
    await client.post(
        "/api/v1/sales/daily-recap", json={"recap_date": D2, "total": 5_000}, headers=h
    )
    assert_reconciled(owner, bid)


async def test_agregat_cocok_setelah_penulisan_bersamaan(client, owner):
    s = await signup(client)
    bid = uuid.UUID(s.business_id)
    await asyncio.gather(
        *[
            client.post(
                "/api/v1/transactions",
                json=tx_payload(
                    type="expense", amount=1_000 + i, category_code="bahan_baku", occurred_on=D1
                ),
                headers=s.headers,
            )
            for i in range(12)
        ]
    )
    assert_reconciled(owner, bid)
    assert agg_by_day(owner, bid)[D1]["tx_count"] == 12


async def test_agregat_cocok_setelah_sinkronisasi_dengan_operasi_buruk(client, owner):
    s = await signup(client)
    bid = uuid.UUID(s.business_id)
    ops = [
        {
            "type": "create_transaction",
            "client_uuid": str(uuid.uuid4()),
            "payload": {"type": "sale", "amount": a, "occurred_on": D1},
        }
        for a in (1_000, -5, 2_000)
    ]
    await client.post("/api/v1/sync/batch", json={"operations": ops}, headers=s.headers)
    assert_reconciled(owner, bid)
