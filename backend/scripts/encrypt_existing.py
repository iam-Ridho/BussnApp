"""Enkripsi data lama yang masih berupa teks biasa (PRD 5.1): receipts.ocr_json,
import_rows.description, chat_messages.content. Aman dijalankan berulang (idempoten).

Jalankan dari folder backend/ setelah DATA_ENCRYPTION_KEY diatur:
    uv run python -m scripts.encrypt_existing
"""

import asyncio
import json
from uuid import UUID

from sqlalchemy import text

from app.core.crypto import encrypt_json, encrypt_text, is_encrypted
from app.core.db import plain_session, tenant_session


def _already(value: object) -> bool:
    if isinstance(value, dict):
        return set(value) == {"enc"} and is_encrypted(value["enc"])
    return is_encrypted(value)


async def encrypt_business(bid: UUID) -> dict[str, int]:
    counts = {"receipts": 0, "import_rows": 0, "chat_messages": 0}
    async with tenant_session(bid) as s:
        for r in (await s.execute(text("SELECT id, ocr_json FROM receipts"))).all():
            value = r.ocr_json if not isinstance(r.ocr_json, str) else json.loads(r.ocr_json)
            if value is None or _already(value):
                continue
            await s.execute(
                text("UPDATE receipts SET ocr_json = CAST(:v AS jsonb) WHERE id = :id"),
                {"v": json.dumps(encrypt_json(value, bid)), "id": r.id},
            )
            counts["receipts"] += 1
        rows = (
            await s.execute(
                text(
                    "SELECT x.id, x.description FROM import_rows x "
                    "JOIN imports p ON p.id = x.import_id"
                )
            )
        ).all()
        for r in rows:
            if r.description is None or is_encrypted(r.description):
                continue
            await s.execute(
                text("UPDATE import_rows SET description = :v WHERE id = :id"),
                {"v": encrypt_text(r.description, bid), "id": r.id},
            )
            counts["import_rows"] += 1
        for r in (await s.execute(text("SELECT id, content FROM chat_messages"))).all():
            if is_encrypted(r.content):
                continue
            await s.execute(
                text("UPDATE chat_messages SET content = :v WHERE id = :id"),
                {"v": encrypt_text(r.content, bid), "id": r.id},
            )
            counts["chat_messages"] += 1
    return counts


async def main() -> None:
    async with plain_session() as s:
        ids = [r.id for r in (await s.execute(text("SELECT id FROM list_business_ids()"))).all()]
    total = {"receipts": 0, "import_rows": 0, "chat_messages": 0}
    for bid in ids:
        for k, v in (await encrypt_business(bid)).items():
            total[k] += v
    print(f"usaha diperiksa: {len(ids)}; dienkripsi: {total}")


if __name__ == "__main__":
    asyncio.run(main())
