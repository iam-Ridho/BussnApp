"""Konfigurasi tes bersama. Kunci enkripsi khusus tes dipakai bila belum ada di lingkungan,
sehingga tes dapat dijalankan tanpa .env (mis. di CI). Jangan pakai kunci ini di produksi."""

import base64
import os

os.environ.setdefault("DATA_ENCRYPTION_KEY", base64.b64encode(b"\x07" * 32).decode())
