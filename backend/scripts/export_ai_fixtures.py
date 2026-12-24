"""Tulis ulang fixture builder di contracts/ai/fixtures/builder/ dari skenario golden.

Jalankan dari folder backend/: uv run python -m scripts.export_ai_fixtures
Fixture dijaga tes: bila FactsBuilder berubah, tes gagal sampai fixture ini ditinjau dan diekspor.
"""

import json
from pathlib import Path

from tests.golden.scenario import build_all

OUT = Path(__file__).resolve().parents[2] / "contracts" / "ai" / "fixtures" / "builder"


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, payload in build_all().items():
        (OUT / name).write_text(
            json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
        print("ditulis:", OUT / name)


if __name__ == "__main__":
    main()
