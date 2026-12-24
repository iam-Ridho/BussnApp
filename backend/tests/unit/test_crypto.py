import base64
import os
import uuid
from types import SimpleNamespace

import pytest

from app.core import crypto


def _key() -> str:
    return base64.b64encode(os.urandom(32)).decode()


@pytest.fixture
def keyring(monkeypatch):
    def configure(current: str | None, old: str = ""):
        monkeypatch.setattr(
            crypto,
            "get_settings",
            lambda: SimpleNamespace(data_encryption_key=current, data_encryption_keys_old=old),
        )
        crypto.reset_keyring_cache()

    yield configure
    crypto.reset_keyring_cache()


def test_enkripsi_teks_bolak_balik_dan_nonce_acak(keyring):
    keyring(_key())
    ctx = uuid.uuid4()
    a, b = crypto.encrypt_text("rahasia warung", ctx), crypto.encrypt_text("rahasia warung", ctx)
    assert a != b  # nonce berbeda tiap enkripsi
    assert crypto.is_encrypted(a) and "rahasia" not in a
    assert crypto.decrypt_text(a, ctx) == crypto.decrypt_text(b, ctx) == "rahasia warung"


def test_konteks_aad_mengikat_ciphertext_ke_usaha(keyring):
    keyring(_key())
    a, b = uuid.uuid4(), uuid.uuid4()
    ct = crypto.encrypt_text("data usaha A", a)
    with pytest.raises(crypto.DecryptionError):
        crypto.decrypt_text(ct, b)


def test_ciphertext_rusak_ditolak(keyring):
    keyring(_key())
    ct = crypto.encrypt_text("x", None)
    head, blob = ct.rsplit(":", 1)
    raw = bytearray(base64.b64decode(blob))
    raw[-1] ^= 1
    with pytest.raises(crypto.DecryptionError):
        crypto.decrypt_text(f"{head}:{base64.b64encode(bytes(raw)).decode()}")
    with pytest.raises(crypto.DecryptionError):
        crypto.decrypt_text("enc:v1:zzzz:bukan-base64!!")


def test_rotasi_kunci_kunci_lama_tetap_bisa_membaca(keyring):
    old = _key()
    keyring(old)
    ct = crypto.encrypt_text("dibuat dengan kunci lama", None)
    blob = crypto.encrypt_bytes(b"gambar", None)
    new = _key()
    keyring(new, old)
    assert crypto.decrypt_text(ct) == "dibuat dengan kunci lama"
    assert crypto.decrypt_bytes(blob) == b"gambar"
    assert crypto.encrypt_text("baru", None).split(":")[2] != ct.split(":")[2]  # kid kunci baru
    keyring(new)  # tanpa kunci lama, data lama tak terbaca
    with pytest.raises(crypto.DecryptionError):
        crypto.decrypt_text(ct)
    with pytest.raises(crypto.DecryptionError):
        crypto.decrypt_bytes(blob)


def test_data_lama_tanpa_awalan_dibaca_apa_adanya(keyring):
    keyring(_key())
    assert crypto.decrypt_text("teks lama") == "teks lama"
    assert crypto.decrypt_json({"merchant": "Toko"}) == {"merchant": "Toko"}
    assert crypto.decrypt_json('{"a": 1}') == {"a": 1}


def test_json_dibungkus_dan_tetap_valid(keyring):
    keyring(_key())
    ctx = uuid.uuid4()
    env = crypto.encrypt_json({"merchant": "Toko Maju", "total": 12000}, ctx)
    assert set(env) == {"enc"} and "Toko" not in env["enc"]
    assert crypto.decrypt_json(env, ctx) == {"merchant": "Toko Maju", "total": 12000}


@pytest.mark.parametrize(
    ("value", "message"),
    [
        (None, "belum diatur"),
        ("bukan base64!!", "base64"),
        (base64.b64encode(b"pendek").decode(), "32 byte"),
    ],
)
def test_konfigurasi_kunci_tidak_valid(keyring, value, message):
    keyring(value)
    with pytest.raises(crypto.CryptoConfigError, match=message):
        crypto.encrypt_text("x")
