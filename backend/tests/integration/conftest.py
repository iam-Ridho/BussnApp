"""Fixture bersama untuk tes yang memakai database sungguhan."""

import httpx
import pytest
from sqlalchemy import create_engine, text
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.core import db
from app.core.config import get_settings
from app.main import app


@pytest.fixture
def owner():
    """Koneksi sebagai pemilik tabel (melewati RLS) untuk menyiapkan dan memeriksa data."""
    eng = create_engine(get_settings().migrator_database_url, poolclass=NullPool)
    try:
        with eng.begin() as c:
            c.execute(text("SELECT failed_login_count FROM users LIMIT 0"))
    except Exception:
        pytest.skip("Database belum termigrasi: jalankan `uv run alembic upgrade head`")
    yield eng
    eng.dispose()


@pytest.fixture
def app_db(monkeypatch):
    """Ganti sessionmaker global dengan yang tanpa pool.

    Setiap tes async punya event loop sendiri; koneksi pool dari loop lama tidak boleh
    dipakai ulang, jadi tes memakai NullPool (koneksi baru tiap sesi)."""
    engine = create_async_engine(get_settings().app_database_url, poolclass=NullPool)
    monkeypatch.setattr(db, "_sessionmaker", async_sessionmaker(engine, expire_on_commit=False))
    return db._sessionmaker


@pytest.fixture
async def client(owner, app_db):
    """Klien HTTP ke aplikasi sungguhan; data uji (email 'it-%') dibersihkan sebelum/sesudah."""

    def clean():
        with owner.begin() as c:
            c.execute(text("DELETE FROM users WHERE email LIKE 'it-%'"))

    clean()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as c:
        yield c
    clean()
