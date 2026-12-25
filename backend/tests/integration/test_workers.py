"""Worker arq dan penjadwalan (butuh Redis di localhost:6379; dilewati bila tidak ada)."""

import asyncio
import uuid
from datetime import datetime
from types import SimpleNamespace
from zoneinfo import ZoneInfo

import pytest
from sqlalchemy import text

from app.core.config import get_settings
from app.services import jobs
from app.workers import arq_worker
from tests.integration.helpers import signup
from tests.integration.test_tahap5 import seed_days

pytestmark = pytest.mark.integration


@pytest.fixture
async def redis_on(monkeypatch):
    from arq import create_pool
    from arq.connections import RedisSettings

    settings = get_settings()
    try:
        pool = await create_pool(RedisSettings.from_dsn(settings.redis_url), retry=0)
    except Exception:
        pytest.skip("Redis tidak tersedia di REDIS_URL")
    await pool.flushall()
    monkeypatch.setattr(
        "app.services.jobs.get_settings",
        lambda: SimpleNamespace(**{**settings.model_dump(), "background_jobs": True}),
    )
    await jobs.reset_pool()
    yield pool
    await jobs.reset_pool()
    await pool.flushall()
    await pool.aclose()


async def _run_worker():
    from arq.worker import create_worker

    worker = create_worker(arq_worker.WorkerSettings, burst=True, poll_delay=0.1)
    await worker.async_run()
    await worker.close()


async def test_hitung_ulang_ditunda_digabung_lalu_dijalankan(client, owner, redis_on):
    s = await signup(client)
    seed_days(owner, s.business_id, 3)
    bid = uuid.UUID(s.business_id)
    for _ in range(5):  # banyak penulisan beruntun -> satu pekerjaan
        await jobs.schedule_recompute(bid)
    queued = await redis_on.queued_jobs()
    assert len(queued) == 1 and queued[0].function == "recompute_task"
    delay = queued[0].score / 1000 - datetime.now().timestamp()
    assert 3 <= delay <= 6  # ditunda sekitar 5 detik

    with owner.begin() as c:
        before = c.execute(
            text("SELECT count(*) FROM score_runs WHERE business_id = :b"), {"b": s.business_id}
        ).scalar_one()
    await asyncio.sleep(5.5)
    await _run_worker()
    with owner.begin() as c:
        after = c.execute(
            text("SELECT count(*) FROM score_runs WHERE business_id = :b"), {"b": s.business_id}
        ).scalar_one()
    assert before == 0 and after == 1  # hasil sudah dihitung sebelum ada yang membuka layar
    assert await redis_on.queued_jobs() == []
    await jobs.schedule_recompute(bid)  # setelah selesai, penjadwalan baru diterima lagi
    assert len(await redis_on.queued_jobs()) == 1


async def test_ekspor_diantrekan_ke_worker_lalu_selesai(client, redis_on):
    s = await signup(client)
    r = await client.post("/api/v1/me/export", headers=s.headers)
    assert r.status_code == 202
    job_id = r.json()["job_id"]
    assert (await client.get(f"/api/v1/jobs/{job_id}", headers=s.headers)).json()[
        "status"
    ] == "queued"
    assert [q.function for q in await redis_on.queued_jobs()] == ["run_job_task"]
    await _run_worker()
    job = (await client.get(f"/api/v1/jobs/{job_id}", headers=s.headers)).json()
    assert job["status"] == "done" and job["download_url"]


async def test_redis_mati_tidak_menggagalkan_penulisan_dan_pekerjaan_tetap_jalan(
    client, monkeypatch
):
    settings = get_settings()
    monkeypatch.setattr(
        "app.services.jobs.get_settings",
        lambda: SimpleNamespace(
            **{
                **settings.model_dump(),
                "background_jobs": True,
                "redis_url": "redis://127.0.0.1:6399/0",
            }
        ),
    )
    await jobs.reset_pool()
    s = await signup(client)
    started = asyncio.get_event_loop().time()
    r = await client.post(
        "/api/v1/transactions",
        headers=s.headers,
        json={
            "client_uuid": str(uuid.uuid4()),
            "type": "sale",
            "amount": 1000,
            "occurred_on": datetime.now(ZoneInfo("Asia/Makassar")).date().isoformat(),
            "tag": "usaha",
        },
    )
    assert r.status_code == 201  # penulisan tetap berhasil
    export = await client.post("/api/v1/me/export", headers=s.headers)
    assert export.status_code == 202
    job = (await client.get(f"/api/v1/jobs/{export.json()['job_id']}", headers=s.headers)).json()
    assert job["status"] == "done"  # cadangan: dikerjakan di proses API
    assert (
        asyncio.get_event_loop().time() - started < 8
    )  # percobaan Redis dibatasi (tidak menggantung)
    await jobs.reset_pool()


async def test_pekerjaan_terjadwal_menyaring_jam_lokal(client, owner, monkeypatch):
    s = await signup(client)
    seed_days(owner, s.business_id, 15)
    bid = uuid.UUID(s.business_id)
    last_day = datetime(2026, 11, 30, 23, 30, tzinfo=ZoneInfo("Asia/Makassar"))
    mid_day = datetime(2026, 11, 15, 23, 30, tzinfo=ZoneInfo("Asia/Makassar"))

    def count(table):
        with owner.begin() as c:
            return c.execute(
                text(f"SELECT count(*) FROM {table} WHERE business_id = :b"), {"b": s.business_id}
            ).scalar_one()

    monkeypatch.setattr(arq_worker, "local_now", lambda tz: mid_day)
    await arq_worker.monthly_snapshot_task({})
    assert count("score_snapshots") == 0  # bukan hari terakhir bulan
    monkeypatch.setattr(arq_worker, "local_now", lambda tz: last_day)
    await arq_worker.monthly_snapshot_task({})
    assert count("score_snapshots") == 1

    monkeypatch.setattr(arq_worker, "local_now", lambda tz: last_day.replace(hour=12))
    await arq_worker.nightly_task({})  # bukan jam 02: dilewati
    assert count("score_runs") == 1  # hanya milik snapshot tadi
    monkeypatch.setattr(arq_worker, "local_now", lambda tz: last_day.replace(hour=2))
    with owner.begin() as c:
        c.execute(
            text("UPDATE businesses SET data_version = data_version + 1 WHERE id = :b"), {"b": bid}
        )
    await arq_worker.nightly_task({})
    assert count("score_runs") == 2

    with owner.begin() as c:
        c.execute(
            text(
                "INSERT INTO chat_messages (business_id, role, content, created_at) "
                "VALUES (:b, 'user', 'x', now() - interval '100 days')"
            ),
            {"b": bid},
        )
    monkeypatch.setattr(arq_worker, "local_now", lambda tz: last_day.replace(hour=12))
    await arq_worker.retention_task({})
    assert count("chat_messages") == 1  # jam bukan 03
    monkeypatch.setattr(arq_worker, "local_now", lambda tz: last_day.replace(hour=3))
    await arq_worker.retention_task({})
    assert count("chat_messages") == 0


async def test_daftar_usaha_untuk_pekerjaan_terjadwal(client):
    a, b = await signup(client), await signup(client)
    ids = {i for i, _ in await arq_worker.list_businesses()}
    assert {uuid.UUID(a.business_id), uuid.UUID(b.business_id)} <= ids
