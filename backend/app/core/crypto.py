"""Enkripsi kolom sensitif tingkat aplikasi: AES-256-GCM (PRD 5.1, PDP-06).

Format teks: `enc:v1:<kid>:<base64(nonce12 + ciphertext + tag)>`. `kid` = 4 byte pertama SHA-256
kunci (hex), sehingga kunci lama tetap dapat membaca saat rotasi. AAD mengikat ciphertext ke
konteks (id usaha), jadi ciphertext yang disalin ke usaha lain gagal didekripsi.
Nilai tanpa awalan `enc:` dianggap data lama (belum terenkripsi) dan dikembalikan apa adanya
agar migrasi bertahap aman; `scripts/encrypt_existing.py` mengenkripsi sisa data lama.
"""

import base64
import hashlib
import json
import os
from functools import lru_cache
from typing import Any
from uuid import UUID

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

from app.core.config import get_settings

PREFIX = "enc:v1:"
NONCE_BYTES = 12


class CryptoConfigError(RuntimeError):
    """Kunci enkripsi belum dikonfigurasi atau tidak valid."""


class DecryptionError(ValueError):
    """Ciphertext rusak, kunci salah, atau konteks (AAD) tidak cocok."""


def _decode_key(raw: str) -> bytes:
    try:
        key = base64.b64decode(raw, validate=True)
    except ValueError as exc:
        raise CryptoConfigError("DATA_ENCRYPTION_KEY bukan base64 yang valid") from exc
    if len(key) != 32:
        raise CryptoConfigError("DATA_ENCRYPTION_KEY harus 32 byte (AES-256)")
    return key


def _kid(key: bytes) -> str:
    return hashlib.sha256(key).digest()[:4].hex()


@lru_cache
def _keyring() -> tuple[tuple[str, bytes], dict[str, bytes]]:
    settings = get_settings()
    if not settings.data_encryption_key:
        raise CryptoConfigError("DATA_ENCRYPTION_KEY belum diatur")
    current = _decode_key(settings.data_encryption_key)
    ring = {_kid(current): current}
    for raw in filter(None, (x.strip() for x in settings.data_encryption_keys_old.split(","))):
        old = _decode_key(raw)
        ring[_kid(old)] = old
    return (_kid(current), current), ring


def reset_keyring_cache() -> None:
    _keyring.cache_clear()


def _aad(context: UUID | str | None) -> bytes | None:
    return str(context).encode() if context is not None else None


def is_encrypted(value: Any) -> bool:
    return isinstance(value, str) and value.startswith(PREFIX)


def encrypt_text(plaintext: str, context: UUID | str | None = None) -> str:
    (kid, key), _ = _keyring()
    nonce = os.urandom(NONCE_BYTES)
    ct = AESGCM(key).encrypt(nonce, plaintext.encode("utf-8"), _aad(context))
    return f"{PREFIX}{kid}:{base64.b64encode(nonce + ct).decode()}"


def decrypt_text(value: str, context: UUID | str | None = None) -> str:
    if not is_encrypted(value):
        return value  # data lama sebelum enkripsi diaktifkan
    try:
        kid, blob = value[len(PREFIX) :].split(":", 1)
        _, ring = _keyring()
        key = ring[kid]
        raw = base64.b64decode(blob, validate=True)
        return AESGCM(key).decrypt(raw[:NONCE_BYTES], raw[NONCE_BYTES:], _aad(context)).decode()
    except (KeyError, ValueError, InvalidTag) as exc:
        raise DecryptionError("gagal mendekripsi data") from exc


def encrypt_bytes(data: bytes, context: UUID | str | None = None) -> bytes:
    (_, key), _ = _keyring()
    nonce = os.urandom(NONCE_BYTES)
    return nonce + AESGCM(key).encrypt(nonce, data, _aad(context))


def decrypt_bytes(blob: bytes, context: UUID | str | None = None) -> bytes:
    _, ring = _keyring()
    for key in ring.values():  # berkas tidak membawa kid; coba kunci aktif lalu kunci lama
        try:
            return AESGCM(key).decrypt(blob[:NONCE_BYTES], blob[NONCE_BYTES:], _aad(context))
        except InvalidTag:
            continue
    raise DecryptionError("gagal mendekripsi berkas")


def encrypt_json(value: Any, context: UUID | str | None = None) -> dict[str, str]:
    """Untuk kolom jsonb: dibungkus objek `{"enc": "enc:v1:..."}` agar tetap JSON valid."""
    return {"enc": encrypt_text(json.dumps(value, ensure_ascii=False), context)}


def decrypt_json(value: Any, context: UUID | str | None = None) -> Any:
    if isinstance(value, str):
        try:
            value = json.loads(value)
        except ValueError:
            return value
    if isinstance(value, dict) and set(value) == {"enc"} and is_encrypted(value["enc"]):
        return json.loads(decrypt_text(value["enc"], context))
    return value  # data lama
