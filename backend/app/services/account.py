"""Akun pengguna: verifikasi kata sandi (dengan kunci), ekspor data, dan penghapusan (UU PDP)."""

import asyncio
import json
import math
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from typing import Any
from uuid import UUID

from sqlalchemy import text

from app.core.crypto import decrypt_json, decrypt_text
from app.core.db import plain_session, tenant_session
from app.core.errors import AppError
from app.core.security import verify_password
from app.core.storage import get_storage

MAX_FAILED = 5
LOCK_DURATION = timedelta(minutes=15)

# (nama bagian, SQL). Tabel anak tanpa business_id digabung ke induknya sehingga RLS induk
# membatasi hasil ke usaha ini.
EXPORT_QUERIES: list[tuple[str, str]] = [
    ("usaha", "SELECT * FROM businesses"),
    ("akun", "SELECT * FROM accounts"),
    ("aset_setup", "SELECT * FROM setup_assets"),
    ("utang_setup", "SELECT * FROM setup_debts"),
    ("transaksi", "SELECT * FROM transactions ORDER BY occurred_on, created_at"),
    (
        "item_transaksi",
        "SELECT x.* FROM transaction_items x JOIN transactions p ON p.id = x.transaction_id",
    ),
    ("struk", "SELECT * FROM receipts ORDER BY created_at"),
    ("impor", "SELECT * FROM imports ORDER BY created_at"),
    (
        "baris_impor",
        "SELECT x.* FROM import_rows x JOIN imports p ON p.id = x.import_id ORDER BY x.created_at",
    ),
    ("rekap_harian", "SELECT * FROM daily_recaps"),
    ("produk", "SELECT * FROM products"),
    ("resep", "SELECT x.* FROM recipes x JOIN products p ON p.id = x.product_id"),
    ("master_barang", "SELECT * FROM item_master"),
    (
        "alias_barang",
        "SELECT x.* FROM item_aliases x JOIN item_master p ON p.id = x.item_master_id",
    ),
    (
        "riwayat_harga",
        "SELECT x.* FROM price_history x JOIN item_master p ON p.id = x.item_master_id",
    ),
    (
        "mutasi_stok",
        "SELECT x.* FROM stock_movements x JOIN item_master p ON p.id = x.item_master_id",
    ),
    ("skor", "SELECT * FROM score_runs ORDER BY created_at"),
    ("snapshot_skor", "SELECT * FROM score_snapshots ORDER BY month"),
    ("masalah", "SELECT * FROM problems ORDER BY created_at"),
    ("anomali", "SELECT * FROM anomalies ORDER BY created_at"),
    ("kartu_aksi", "SELECT * FROM action_cards ORDER BY created_at"),
    ("rencana_growth", "SELECT * FROM growth_plans ORDER BY created_at"),
    ("pesan_chat", "SELECT * FROM chat_messages ORDER BY created_at"),
]


def _plain(value: Any) -> Any:
    if isinstance(value, (datetime, date)):
        return value.isoformat()
    if isinstance(value, Decimal):
        return str(value)
    if isinstance(value, UUID):
        return str(value)
    if isinstance(value, (bytes, bytearray, memoryview)):
        return None
    if isinstance(value, dict):
        return {k: _plain(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [_plain(v) for v in value]
    return value


async def verify_password_with_lock(user_id: UUID, password: str) -> None:
    """Periksa kata sandi untuk tindakan berisiko, dengan kunci akun yang sama seperti login."""
    now = datetime.now(UTC)
    failed = False
    async with plain_session() as s:
        row = (
            await s.execute(
                text("SELECT password_hash, locked_until FROM users WHERE id = :id"),
                {"id": user_id},
            )
        ).first()
        if row is None:
            raise AppError(401, "UNAUTHORIZED", "Akun tidak ditemukan atau sudah dihapus.")
        if row.locked_until is not None and row.locked_until > now:
            seconds = math.ceil((row.locked_until - now).total_seconds())
            raise AppError(
                429,
                "ACCOUNT_LOCKED",
                f"Terlalu banyak percobaan gagal. Coba lagi dalam {math.ceil(seconds / 60)} menit.",
                headers={"Retry-After": str(seconds)},
            )
        ok = await asyncio.to_thread(verify_password, row.password_hash, password)
        if ok:
            await s.execute(
                text("UPDATE users SET failed_login_count = 0, locked_until = NULL WHERE id = :id"),
                {"id": user_id},
            )
        else:
            await s.execute(
                text(
                    "UPDATE users SET "
                    " failed_login_count = CASE WHEN failed_login_count + 1 >= :max "
                    "   THEN 0 ELSE failed_login_count + 1 END, "
                    " locked_until = CASE WHEN failed_login_count + 1 >= :max "
                    "   THEN :until ELSE locked_until END WHERE id = :id"
                ),
                {"max": MAX_FAILED, "until": now + LOCK_DURATION, "id": user_id},
            )
            failed = True
    if failed:  # dilempar setelah commit agar hitungan gagal tersimpan
        raise AppError(403, "PASSWORD_INVALID", "Kata sandi salah.")


async def build_export(user_id: UUID, business_id: UUID | None) -> dict[str, Any]:
    """Seluruh data pengguna dalam satu dokumen JSON. Kolom terenkripsi didekripsi di sini."""
    async with plain_session() as s:
        user = (
            await s.execute(
                text("SELECT id, email, created_at FROM users WHERE id = :id"), {"id": user_id}
            )
        ).one()
        consents = (
            (
                await s.execute(
                    text(
                        "SELECT type, version, granted, created_at FROM consents "
                        "WHERE user_id = :id ORDER BY created_at"
                    ),
                    {"id": user_id},
                )
            )
            .mappings()
            .all()
        )
    doc: dict[str, Any] = {
        "format_version": "1.0",
        "exported_at": datetime.now(UTC).isoformat(),
        "pengguna": _plain({"id": user.id, "email": user.email, "created_at": user.created_at}),
        "persetujuan": [_plain(dict(c)) for c in consents],
        "catatan": (
            "Gambar struk tidak disertakan karena dihapus otomatis 30 hari setelah konfirmasi."
        ),
    }
    if business_id is None:
        return doc
    async with tenant_session(business_id) as s:
        for name, sql in EXPORT_QUERIES:
            rows = (await s.execute(text(sql))).mappings().all()
            out = []
            for r in rows:
                d = dict(r)
                if name == "struk" and d.get("ocr_json") is not None:
                    d["ocr_json"] = decrypt_json(d["ocr_json"], business_id)
                if name == "baris_impor" and d.get("description"):
                    d["description"] = decrypt_text(d["description"], business_id)
                if name == "pesan_chat" and d.get("content"):
                    d["content"] = decrypt_text(d["content"], business_id)
                d.pop("image_key", None)
                out.append(_plain(d))
            doc[name] = out
    return doc


async def delete_account_data(user_id: UUID, business_id: UUID | None) -> dict[str, int]:
    """Hapus permanen: objek penyimpanan, seluruh data usaha, berkas ekspor, lalu pengguna.

    Tabel usaha terhapus lewat ON DELETE CASCADE dari `businesses`; `consents` dan
    `refresh_tokens` lewat cascade dari `users`."""
    from app.services.audit import audit

    # Dicatat sebelum pengguna dihapus; FK audit_logs.user_id kemudian menjadi NULL
    await audit("account.deleted", user_id=user_id, business_id=business_id)
    storage = get_storage()
    removed_objects = 0
    if business_id is not None:
        async with tenant_session(business_id) as s:
            keys = [
                r.image_key
                for r in (
                    await s.execute(
                        text("SELECT image_key FROM receipts WHERE image_key IS NOT NULL")
                    )
                ).all()
            ]
        removed_objects += sum(1 for k in keys if storage.delete(k))
    async with plain_session() as s:
        export_keys = [
            r.result_key
            for r in (
                await s.execute(
                    text(
                        "SELECT result_key FROM jobs WHERE user_id = :u AND result_key IS NOT NULL"
                    ),
                    {"u": user_id},
                )
            ).all()
        ]
    removed_objects += sum(1 for k in export_keys if storage.delete(k))
    if business_id is not None:
        async with tenant_session(business_id) as s:
            await s.execute(text("DELETE FROM businesses WHERE id = :b"), {"b": business_id})
    async with plain_session() as s:
        await s.execute(text("DELETE FROM users WHERE id = :u"), {"u": user_id})
        await s.execute(
            text("UPDATE jobs SET result_key = NULL, expires_at = NULL WHERE user_id = :u"),
            {"u": user_id},
        )
    return {"objects_deleted": removed_objects}


def export_bytes(doc: dict[str, Any]) -> bytes:
    return json.dumps(doc, ensure_ascii=False, indent=2).encode("utf-8")
