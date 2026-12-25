"""Sinkronisasi offline: satu operasi buruk tidak boleh menggagalkan seluruh batch."""

import uuid

import pytest
from sqlalchemy import text

from tests.integration.helpers import signup

pytestmark = pytest.mark.integration


def op(client_uuid, **payload):
    base = {"type": "sale", "amount": 1000, "occurred_on": "2026-11-10"}
    base.update(payload)
    return {"type": "create_transaction", "client_uuid": str(client_uuid), "payload": base}


async def test_satu_operasi_buruk_tidak_menggagalkan_batch(client, owner):
    s = await signup(client)
    good1, bad_neg, bad_type, good2 = (uuid.uuid4() for _ in range(4))
    r = await client.post(
        "/api/v1/sync/batch",
        json={
            "operations": [
                op(good1, amount=1000),
                op(bad_neg, amount=-5),  # melanggar CHECK amount > 0
                op(bad_type, type="bukan-tipe"),  # melanggar CHECK type
                op(good2, amount=2000),
            ]
        },
        headers=s.headers,
    )
    assert r.status_code == 200, r.text
    status = {x["client_uuid"]: x["status"] for x in r.json()["results"]}
    assert status[str(good1)] == "ok" and status[str(good2)] == "ok"
    assert status[str(bad_neg)] == "error" and status[str(bad_type)] == "error"
    with owner.begin() as c:
        total = c.execute(
            text("SELECT coalesce(sum(amount),0) FROM transactions WHERE business_id=:b"),
            {"b": uuid.UUID(s.business_id)},
        ).scalar_one()
    assert total == 3000


async def test_kirim_ulang_batch_yang_sama_hasilnya_duplicate(client):
    s = await signup(client)
    cu = uuid.uuid4()
    body = {"operations": [op(cu, amount=4000)]}
    first = await client.post("/api/v1/sync/batch", json=body, headers=s.headers)
    again = await client.post("/api/v1/sync/batch", json=body, headers=s.headers)
    assert first.json()["results"][0]["status"] == "ok"
    assert again.json()["results"][0]["status"] == "duplicate"
