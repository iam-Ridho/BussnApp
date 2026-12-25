"""Hardening Tahap 6: header keamanan, penyamaran PII, penyaringan Sentry, audit, teks terlarang."""

import ast
import re
from pathlib import Path

import httpx
import pytest

from app.ai_gateway.redaction import redact_pii
from app.core.copy import DISCLAIMER_RENTANG, DISCLAIMER_SKOR
from app.core.observability import scrub_event
from app.main import app
from app.services.audit import audit, truncate_ip

ROOT = Path(__file__).resolve().parents[2]


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        ("hubungi andi.s@contoh.co.id ya", "hubungi [email] ya"),
        ("WA saya 0812-3456-7890 atau +62 813 5555 1212", "WA saya [nomor] atau [nomor]"),
        ("rekening 1234567890123 BCA", "rekening [nomor] BCA"),
        ("NIK 3174012345670001", "NIK [nomor]"),
        ("kartu 1234 5678 9012 3456", "kartu [nomor]"),
        (
            "omzet Rp12.500.000 dan 15000000 lalu 3 juta",
            "omzet Rp12.500.000 dan 15000000 lalu 3 juta",
        ),
        ("tanggal 2026-11-30, 14 hari", "tanggal 2026-11-30, 14 hari"),
    ],
)
def test_redact_pii(text, expected):
    assert redact_pii(text) == expected


def test_sentry_scrub_membuang_isi_permintaan_header_rahasia_dan_identitas():
    event = {
        "request": {
            "data": {"password": "rahasia", "email": "a@b.id"},
            "cookies": {"s": "x"},
            "query_string": "email=a@b.id",
            "headers": {"Authorization": "Bearer abc", "Content-Type": "application/json"},
        },
        "user": {"id": "u1", "email": "a@b.id", "ip_address": "1.2.3.4"},
        "extra": {"question": "berapa untung saya?", "n": 3, "nested": {"token": "t", "ok": 1}},
    }
    out = scrub_event(event)
    assert "data" not in out["request"] and "cookies" not in out["request"]
    assert "query_string" not in out["request"]
    assert out["request"]["headers"]["Authorization"] == "[disaring]"
    assert out["request"]["headers"]["Content-Type"] == "application/json"
    assert out["user"] == {"id": "u1"}
    assert out["extra"]["question"] == "[disaring]" and out["extra"]["n"] == 3
    assert out["extra"]["nested"] == {"token": "[disaring]", "ok": 1}
    assert "a@b.id" not in str(out)


def test_ip_audit_dipotong():
    assert truncate_ip("203.0.113.77") == "203.0.113.0/24"
    assert truncate_ip("2001:db8:abcd:1234::1") == "2001:db8:abcd::/48"
    assert truncate_ip("bukan-ip") is None and truncate_ip(None) is None


async def test_audit_menolak_aksi_asing_dan_meta_berisi_data_pribadi():
    with pytest.raises(ValueError, match="tidak dikenal"):
        await audit("aksi.rahasia")
    with pytest.raises(ValueError, match="data pribadi"):
        await audit("auth.login", meta={"Email": "a@b.id"})


async def test_header_keamanan_ada_di_setiap_respons():
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://t") as c:
        for path in ("/api/v1/health", "/api/v1/tidak-ada"):
            r = await c.get(path)
            assert r.headers["strict-transport-security"].startswith("max-age=31536000")
            assert r.headers["x-content-type-options"] == "nosniff"
            assert r.headers["cache-control"] == "no-store"
            assert r.headers["x-frame-options"] == "DENY"


def test_konfigurasi_tls13_contoh_tersedia():
    conf = (ROOT / "deploy" / "nginx-tls.conf.example").read_text()
    assert "ssl_protocols TLSv1.3;" in conf and "TLSv1.2" not in conf.replace("-tls1_2", "")


# ---- DoD #5 / M9: tidak ada kata terlarang 1.4 di teks yang tampil ke pengguna

FORBIDDEN = re.compile(
    r"layak\s+kredit|pasti\s+disetujui|jaminan\s+pinjaman|rekomendasi\s+(bank|lembaga|pinjol)",
    re.IGNORECASE,
)
# scope.py memuat pola penolakan (bukan teks tampil) dan tes tidak dipindai
SKIP = {"scope.py"}


def _string_constants(path: Path):
    tree = ast.parse(path.read_text(encoding="utf-8"))
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str):
            yield node.value


def test_tidak_ada_kata_terlarang_di_kode_template_prompt_dan_kontrak():
    offenders = []
    for path in (ROOT / "app").rglob("*.py"):
        if path.name in SKIP:
            continue
        for s in _string_constants(path):
            if FORBIDDEN.search(s):
                offenders.append((path.name, s[:60]))
    for path in (ROOT.parent / "contracts" / "ai").rglob("*.json"):
        if FORBIDDEN.search(path.read_text(encoding="utf-8")):
            offenders.append((path.name, "kontrak AI"))
    assert offenders == []


def test_disclaimer_baku_sesuai_prd():
    assert DISCLAIMER_SKOR == "Skor ini pemandu kesiapan usaha, bukan penilaian kelayakan kredit."
    assert DISCLAIMER_RENTANG == "Rentang ini perkiraan, bukan jaminan pembiayaan."
    assert not FORBIDDEN.search(DISCLAIMER_SKOR + DISCLAIMER_RENTANG)
