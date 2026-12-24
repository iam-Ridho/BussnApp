# Progress Backend BussnApp

Acuan utama: [PRD_Teknis_BussnApp_Fix.md](PRD_Teknis_BussnApp_Fix.md)  
Status terakhir: **Tahap 1, Tahap 2, dan Perbaikan Tahap 2.5 selesai** — lint `ruff` hijau dan `25` unit/contract test lulus (`28` integration test tersedia di suite `tests/integration/` yang berjalan saat PostgreSQL aktif).

---

## Ringkasan Progres per Tahap

| Tahap | Fokus (PRD Bab 7) | Status | Catatan |
| --- | --- | --- | --- |
| **Tahap 1** | Fondasi, Auth, Persetujuan PDP, Profil & Setup Usaha | Selesai | Migrasi `0001`–`0002`, JWT + refresh rotation, `/me`, `/business/*` |
| **Tahap 2** | Input Transaksi, OCR Struk, Impor CSV, Katalog/Stok, Sync | Selesai | Migrasi `0003`, transaksi idempoten, rekap harian, CSV, sync batch, katalog, stok, OCR mock |
| **Tahap 2.5** | Hardening RLS, Lockout DB, Agregat Atomik & Suite Integration Test | Selesai | Migrasi `0004`, policy `owner_lookup`, `failed_login_count`/`locked_until`, `jsonb_add_ints`, CI & 28 integration test |
| **Tahap 3** | Rule Engine Inti (7 indikator, Skor, Runway, Break-even) & Laporan | Belum mulai | Sprint 2 · Minggu 3 |
| **Tahap 4** | Diagnosis Masalah (`R01`–`R11`), Anomali (`A01`–`A02`), Gate, AI Gateway Inti | Belum mulai | Sprint 2 · Minggu 4 |
| **Tahap 5** | AI Gateway Penuh (Tugas 3–5), Growth, Bank Pack, Retensi & Ekspor/Hapus Akun | Belum mulai | Sprint 3 · Minggu 5 |
| **Tahap 6** | Hardening `K1`–`K9`, Compliance UU PDP, Load Test k6 & Gate Rilis | Belum mulai | Sprint 3 · Minggu 6 |

---

## Yang Sudah Dikerjakan

### 1. Fondasi, Keamanan, CI & Database
- **Konfigurasi & Koneksi DB:** `backend/app/core/config.py`, `backend/app/core/db.py` (`plain_session()` dan `tenant_session(business_id)` dengan `set_config('app.business_id', ..., true)` untuk RLS).
- **Keamanan & Error Envelope:**
  - `backend/app/core/security.py`: hash password `argon2id`, JWT access token (`create_access_token`, `decode_access_token`), refresh token + hash SHA-256.
  - `backend/app/core/errors.py`: format galat standar `{"error": {"code", "message", "fields"}}`.
  - `backend/app/core/deps.py`: `get_token_claims`, `get_current_user_id`, `get_current_business_id`, dan lockout login berbasis database (`failed_login_count`, `locked_until` — kunci 15 menit setelah 5× gagal).
- **Migrasi Alembic (forward-only):**
  - `backend/migrations/versions/0001_foundation.py`: `users`, `consents` (append-only), `refresh_tokens`, `businesses`, `accounts`, `setup_assets`, `setup_debts`, `categories` (10 seed), `transactions`, `scoring_config`, serta RLS & grant role `bussn_app`.
  - `backend/migrations/versions/0002_auth_helpers.py`: fungsi awal `get_user_business_id(uuid)`.
  - `backend/migrations/versions/0003_input_catalog_sync.py`: `receipts`, `imports`, `import_rows`, `daily_recaps`, `streaks`, `daily_aggregates`, `products`, `item_master`, `item_aliases`, `recipes`, `transaction_items`, `price_history`, `stock_movements`, `ai_events`, beserta RLS.
  - `backend/migrations/versions/0004_tenant_lookup_lockout_aggregates.py`:
    - Policy RLS `owner_lookup` (`FOR SELECT`) pada `businesses` berbasis `app.user_id` menggantikan `get_user_business_id`.
    - Kolom `failed_login_count` dan `locked_until` pada `users`.
    - Fungsi `jsonb_add_ints(jsonb, jsonb)` untuk pembaruan `expense_by_category` pada `daily_aggregates` secara atomik.
- **CI Workflow:** `.github/workflows/backend-ci.yml`.

### 2. Endpoint REST API (`/api/v1`)
- **Health (`app/api/health.py`):** `GET /health`, `GET /health/db`
- **Auth (`app/api/auth.py`):** `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`
- **Profil & PDP (`app/api/me.py`):** `GET /me`, `PUT /me/consents`
- **Usaha & Setup (`app/api/business.py`):** `GET /business`, `PUT /business/profile`, `PUT /business/setup` (termasuk hitung Diagnosis Awal)
- **Transaksi & Rekap (`app/api/transactions.py`):** `POST /transactions`, `GET /transactions`, `PATCH /transactions/{id}`, `DELETE /transactions/{id}`, `POST /transactions/bulk-tag`, `POST /sales/quick`, `POST /sales/daily-recap`
- **Impor CSV (`app/api/imports.py`):** `POST /imports/bank-csv`, `POST /imports/{id}/commit`
- **Sync Offline (`app/api/sync.py`):** `POST /sync/batch`, `GET /sync/changes`
- **Katalog & Stok (`app/api/catalog.py`):** `GET/POST/PUT/DELETE /products`, `GET/PATCH /items`, `GET /stock`, `POST /stock/adjust`
- **Struk & OCR (`app/api/receipts.py`, `app/ai_gateway/ocr.py`):** `POST /receipts/scan` (provider `mock` + flag `kolom_kuning` & `total_mismatch` + deteksi duplikat), `POST /receipts/{id}/confirm`, `DELETE /receipts/{id}`

### 3. Rule Engine & Domain Helper
- `backend/app/rule_engine/money.py`: utilitas `Decimal`, `lin()`, pembulatan skor.
- `backend/app/rule_engine/diagnosis_awal.py`: hitung `DiagnosisAwalInput` → `DiagnosisAwalResult`.
- `backend/app/rule_engine/hpp.py`: `compute_product_margin()` (HPP unit, margin Rp, margin %, flag `< 20%`).
- `backend/app/services/ledger.py`: normalisasi nama, kemiripan trigram, `compute_image_phash()`, `classify_receipt_duplicate()`, `parse_bank_csv()`, `bump_data_version()`, `touch_streak()`, dan `apply_tx_to_daily_aggregate()`.

### 4. Kontrak & Pengujian
- Kontrak OpenAPI diekspor ke `contracts/openapi.json` melalui `uv run python -m scripts.export_openapi`.
- Integration test suite di `backend/tests/integration/`: `test_rls.py`, `test_aggregates.py`, `test_auth_flow.py`, `test_flow_sync.py`, `test_flow_transactions.py` (total `28` test dengan `conftest.py` dan `helpers.py`).
- Hasil verifikasi lokal terakhir (dari folder `backend/`):
  - `uv run ruff check .` → `All checks passed!`
  - `uv run pytest -q -m "not integration"` → `25 passed, 28 deselected`

---

## Panduan Tahapan Selanjutnya

Lihat dokumen khusus panduan eksekusi AI: [TAHAPAN_SELANJUTNYA_AI.md](TAHAPAN_SELANJUTNYA_AI.md).
