"""Pembekuan konfigurasi RC (PRD 8.3 aturan Gate 5): perubahan setelah pembekuan harus disengaja."""

import json

import pytest

from scripts.freeze_config import FREEZE_FILE, compute

pytestmark = pytest.mark.integration


def test_konfigurasi_beku(owner):
    assert FREEZE_FILE.exists(), "jalankan: uv run python -m scripts.freeze_config --write"
    frozen = json.loads(FREEZE_FILE.read_text(encoding="utf-8"))
    with owner.connect() as conn:
        now = compute(conn)
    hint = "bila disengaja: tinjau lalu uv run python -m scripts.freeze_config --write --rc <versi>"
    for section in ("scoring_config", "rule_config", "prompts", "ai_contracts", "golden"):
        assert now[section] == frozen[section], f"{section} berubah sejak pembekuan; {hint}"
    assert frozen["golden"]["count"] == 41
    assert frozen["rule_config"]["rules"] == [
        "A01",
        "A02",
        "R01",
        "R02",
        "R03",
        "R04",
        "R05",
        "R06",
        "R07",
        "R08",
        "R09",
        "R10",
        "R11",
    ]
