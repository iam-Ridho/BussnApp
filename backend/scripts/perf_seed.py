"""Siapkan data uji beban K2 (PRD 8.3 Q-07): N usaha, masing-masing 10.000 transaksi.

Pembuatan akun dan profil lewat API (menyentuh jalur nyata); transaksi massal lewat SQL sebagai
pemilik basis data (skrip perkakas, bukan kode aplikasi). Jalankan dengan server API aktif:
    uv run python -m scripts.perf_seed --base-url http://127.0.0.1:8000 --users 50 --tx 10000
Keluaran: perf/users.json (email dan kata sandi) untuk skrip k6."""

import argparse
import json
import uuid
from pathlib import Path

import httpx
from sqlalchemy import create_engine, text

from app.core.config import get_settings

PASSWORD = "Perf-Test-12345"
CONSENTS = [
    {"type": "financial_processing", "version": "1.0", "granted": True},
    {"type": "ai_processing", "version": "1.0", "granted": True},
]
PROFILE = {
    "name": "Usaha Uji Beban",
    "jenis_usaha": "kuliner",
    "lama_usaha_bulan": 24,
    "jumlah_karyawan": 3,
    "nib_status": "punya",
    "rekening_terpisah": True,
}
SEED_SQL = """
INSERT INTO transactions (business_id, account_id, type, category_code, amount, occurred_on, tag,
                          source, client_uuid)
SELECT :b, :a,
       CASE WHEN i % 3 = 0 THEN 'sale' ELSE 'expense' END,
       CASE WHEN i % 3 = 0 THEN NULL
            ELSE (ARRAY['bahan_baku','bahan_baku','kemasan','sewa','tenaga_kerja','utilitas',
                        'transport','pemasaran'])[1 + (i % 8)] END,
       CASE WHEN i % 3 = 0 THEN 40000 + (i % 17) * 5000 ELSE 15000 + (i % 23) * 3000 END,
       current_date - (i % 120),
       CASE WHEN i % 20 = 0 THEN 'pribadi' ELSE 'usaha' END,
       CASE WHEN i % 5 = 0 THEN 'quick_sale' ELSE 'manual' END,
       gen_random_uuid()
FROM generate_series(1, :n) AS i
"""


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-url", default="http://127.0.0.1:8000")
    ap.add_argument("--users", type=int, default=50)
    ap.add_argument("--tx", type=int, default=10_000)
    ap.add_argument("--out", default="perf/users.json")
    args = ap.parse_args()
    engine = create_engine(get_settings().migrator_database_url)
    users = []
    with httpx.Client(base_url=args.base_url, timeout=60) as http:
        for i in range(args.users):
            email = f"perf-{uuid.uuid4().hex[:10]}@contoh.id"
            r = http.post(
                "/api/v1/auth/register",
                json={"email": email, "password": PASSWORD, "consents": CONSENTS},
            )
            r.raise_for_status()
            tok = http.post("/api/v1/auth/login", json={"email": email, "password": PASSWORD})
            tok.raise_for_status()
            h = {"Authorization": f"Bearer {tok.json()['access_token']}"}
            http.put("/api/v1/business/profile", json=PROFILE, headers=h).raise_for_status()
            http.put(
                "/api/v1/business/setup",
                headers=h,
                json={
                    "saldo_kas_awal": 5_000_000,
                    "modal_awal": 5_000_000,
                    "assets": [],
                    "debts": [],
                },
            ).raise_for_status()
            biz = http.get("/api/v1/business", headers=h).json()
            bid = biz.get("id") or biz["business"]["id"]
            with engine.begin() as c:
                acc = c.execute(
                    text("SELECT id FROM accounts WHERE business_id = :b AND is_business LIMIT 1"),
                    {"b": bid},
                ).scalar_one()
                c.execute(text(SEED_SQL), {"b": bid, "a": acc, "n": args.tx})
                c.execute(
                    text("UPDATE businesses SET data_version = data_version + 1 WHERE id = :b"),
                    {"b": bid},
                )
            users.append({"email": email, "password": PASSWORD, "business_id": str(bid)})
            if (i + 1) % 10 == 0:
                print(f"{i + 1}/{args.users} usaha siap", flush=True)
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out).write_text(json.dumps(users, indent=2))
    with engine.begin() as c:
        c.execute(text("ANALYZE transactions"))
    print("selesai:", args.out)


if __name__ == "__main__":
    main()
