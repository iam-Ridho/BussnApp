"""Bekukan konfigurasi penilaian untuk Release Candidate (PRD 8.3 aturan Gate 5).

Menghitung sidik jari (SHA-256) dari: scoring_config, rule_config, versi dan teks prompt,
kontrak JSON Schema AI, dan 41 dataset golden. Hasilnya disimpan di contracts/config.freeze.json.
Tes `test_konfigurasi_beku` membandingkan basis data dan berkas saat ini dengan berkas itu, sehingga
perubahan bobot, ambang, prompt, kontrak, atau golden setelah pembekuan menggagalkan CI sampai
ditinjau dan sengaja dibekukan ulang:
    uv run python -m scripts.freeze_config --write --rc rc1
"""

import argparse
import hashlib
import json
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

from sqlalchemy import create_engine, text
from sqlalchemy.engine import Connection

from app.ai_gateway.prompts import PROMPT_VERSIONS, SYSTEM_PROMPTS
from app.core.config import get_settings

ROOT = Path(__file__).resolve().parents[2]
FREEZE_FILE = ROOT / "contracts" / "config.freeze.json"
AI_DIR = ROOT / "contracts" / "ai"
GOLDEN_DIR = ROOT / "backend" / "tests" / "golden" / "datasets"


def _sha(obj: Any) -> str:
    raw = json.dumps(obj, sort_keys=True, ensure_ascii=False, separators=(",", ":"), default=str)
    return hashlib.sha256(raw.encode()).hexdigest()


def _files_sha(paths: list[Path]) -> str:
    h = hashlib.sha256()
    for p in sorted(paths):
        h.update(p.name.encode())
        h.update(p.read_bytes())
    return h.hexdigest()


def compute(conn: Connection) -> dict[str, Any]:
    scoring = [
        {"key": r.key, "value": r.value, "version": r.version}
        for r in conn.execute(text("SELECT key, value, version FROM scoring_config ORDER BY key"))
    ]
    rules = [
        {"rule_id": r.rule_id, "params": r.params, "kemudahan": r.kemudahan, "enabled": r.enabled}
        for r in conn.execute(
            text("SELECT rule_id, params, kemudahan, enabled FROM rule_config ORDER BY rule_id")
        )
    ]
    golden = sorted(GOLDEN_DIR.glob("*.json"))
    return {
        "scoring_config": {
            "sha256": _sha(scoring),
            "versions": {r["key"]: r["version"] for r in scoring},
        },
        "rule_config": {"sha256": _sha(rules), "rules": [r["rule_id"] for r in rules]},
        "prompts": {"versions": PROMPT_VERSIONS, "sha256": _sha(SYSTEM_PROMPTS)},
        "ai_contracts": {"sha256": _files_sha(sorted(AI_DIR.glob("*.schema.json")))},
        "golden": {"count": len(golden), "sha256": _files_sha(golden)},
    }


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--rc", default="rc1")
    args = ap.parse_args()
    engine = create_engine(get_settings().migrator_database_url)
    with engine.connect() as conn:
        snap = compute(conn)
    if args.write:
        doc = {
            "release_candidate": args.rc,
            "frozen_at": datetime.now(UTC).isoformat(timespec="seconds"),
            **snap,
        }
        FREEZE_FILE.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n")
        print("dibekukan:", FREEZE_FILE)
    else:
        print(json.dumps(snap, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
