# Progress Backend BussnApp

Acuan utama: [PRD_Teknis_BussnApp_Fix.md](PRD_Teknis_BussnApp_Fix.md)  
Status terakhir: **Tahap 1 sampai Tahap 6 selesai (RC1 dibekukan)** — lint `ruff` hijau; unit/contract/golden test lulus dan `129` integration test lulus saat PostgreSQL aktif (`uv run pytest -q` → `313 passed`, 0 dilewati, dengan PostgreSQL dan Redis aktif; lihat `GATE_REPORT.md`).

---

## Ringkasan Progres per Tahap

| Tahap | Fokus (PRD Bab 7) | Status | Catatan |
| --- | --- | --- | --- |
| **Tahap 1** | Fondasi, Auth, Persetujuan PDP, Profil & Setup Usaha | Selesai | Migrasi `0001`–`0002`, JWT + refresh rotation, `/me`, `/business/*` |
| **Tahap 2** | Input Transaksi, OCR Struk, Impor CSV, Katalog/Stok, Sync | Selesai | Migrasi `0003`, transaksi idempoten, rekap harian, CSV, sync batch, katalog, stok, OCR mock |
| **Tahap 2.5** | Hardening RLS, Lockout DB, Agregat Atomik & Suite Integration Test | Selesai | Migrasi `0004`, policy `owner_lookup`, `failed_login_count`/`locked_until`, `jsonb_add_ints`, CI & 28 integration test |
| **Tahap 3** | Rule Engine Inti (7 indikator, Skor, Runway, Break-even) & Laporan | Selesai | Migrasi `0005`, `reports.py`, `scoring.py`, 6 endpoint laporan/diagnosis, golden 1–20, skema AI & kerangka gateway |
| **Tahap 4** | Diagnosis Masalah (`R01`–`R11`), Anomali (`A01`–`A02`), Gate, AI Gateway Inti | Selesai | Migrasi `0006`, `problems.py`/`anomalies.py`/`growth.py`, 7 endpoint baru, FactsBuilder, `generate()` + fallback, golden 41 dataset |
| **Tahap 5** | AI Gateway Penuh (Tugas 3–5), Growth, Bank Pack, Retensi & Ekspor/Hapus Akun | Selesai | Migrasi `0007`, Action Plan, chat, Growth Plan, Bank Pack, worker arq, retensi, ekspor/hapus akun, AES-256-GCM |
| **Tahap 6** | Hardening `K1`–`K9`, Compliance UU PDP, Load Test k6 & Gate Rilis | Selesai (K1, K3, K4, K8, K9 di luar jangkauan backend) | Migrasi `0008`, audit_logs, header keamanan, PDP 10/10, k6, pembekuan RC, `GATE_REPORT.md` |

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
  - `uv run pytest -q -m "not integration"` → `25 passed, 28 deselected` (verifikasi akhir Tahap 3: lihat status di atas)

### 5. Tahap 3 — Rule Engine Inti & Laporan
- **Migrasi `0005`:** `rule_config` (seed `R01`–`R11`, `A01`, `A02`; read-only untuk `bussn_app`), `score_runs` (RLS, unik per `data_version` + `as_of` + `config_version`), `score_snapshots` (RLS), dan mengaktifkan indikator G, E, B di `scoring_config`.
- **Rule Engine murni:** `windows.py` (struktur `DayRecord`/`Ledger`, jendela W30/W90, streak), `reports.py` (Laba Rugi, Arus Kas, Neraca, Runway, Tren), `scoring.py` (7 indikator, skor, provisional, confidence `K`, Break-even, `Metrics` untuk aturan Tahap 4).
- **Lapisan data:** `app/services/rule_data.py` (membaca DB -> `Ledger`; hanya membaca).
- **Endpoint:** `GET /reports/profit-loss`, `/reports/cash-flow`, `/reports/balance-sheet`, `/reports/trends`, `GET /diagnosis` (cache di `score_runs`), `GET /diagnosis/history`.
- **AI:** 5 tugas JSON Schema + fixture di `contracts/ai/`; `app/ai_gateway/gateway.py` (persetujuan `ai_processing`, batas 30 chat & 100 scan/hari, `AI_CONSENT_REQUIRED`, `AI_RATE_LIMIT`, validasi skema). Pemanggilan penyedia, validator, dan fallback baru di Tahap 4.
- **Golden test:** `backend/tests/golden/` — 20 dataset dengan nilai harapan yang diturunkan dengan tangan (kolom `derivation`).
- **Keputusan MVP yang perlu ditinjau:** lihat docstring `app/rule_engine/scoring.py` dan `reports.py`.

### 6. Tahap 4 — Masalah, Anomali, Gerbang, Proyeksi & AI Gateway Inti
- **Migrasi `0006`:** `problems` (indeks unik parsial: satu masalah terbuka per aturan), `anomalies` (`event_key` unik), `action_cards`, `growth_plans`, `chat_messages`, dan `ai_cache` (semua RLS `tenant_isolation`; tiga tabel terakhir penulisnya di Tahap 5).
- **Rule Engine murni:** `problems.py` (R01–R11, skor Dampak × Kemudahan, urutan prioritas, target minggu), `anomalies.py` (A01 lonjakan kategori, A02 kenaikan harga), `growth.py` (Proyeksi Modal Berentang, `g_m`, Gerbang Kesiapan), `display.py` (format Indonesia).
- **Evaluasi per versi data:** `app/services/evaluation.py` (`ensure_evaluation`): A01 → `A_tinggi` → diagnosis → masalah → `score_runs`, dengan advisory lock per usaha. Siklus masalah: aktif → selesai setelah 7 hari tidak terpicu, `diabaikan` 30 hari.
- **Endpoint:** `GET /diagnosis/gate`, `GET|PATCH /problems`, `GET|PATCH /anomalies`, `POST /growth/projection`, `POST /ai/narrative`. `POST /receipts/{id}/confirm` kini mencocokkan nama item dengan trigram ≥ 0,6 dan memicu A02 (`impacts.anomalies` berisi id anomali).
- **AI Gateway:** `facts_builder.py` (Tugas 2–5, cek PII), `numbers.py` (validator numerik G2, `fact_refs` G4), `providers.py` (antarmuka + `mock`), `gateway.generate()` (cache G8, timeout 8 dtk + 1 ulang, 1× perbaikan, template tetap G7, `ai_events`), fixture di `contracts/ai/fixtures/builder/`.
- **Golden test:** 41 dataset (21–41 untuk masalah, anomali, gerbang, proyeksi) dengan derivasi tangan. Penyedia OpenAI/Gemini **belum** ada (hanya `mock`); tanpa adaptor, tugas AI memakai template tetap.
- **Keputusan MVP yang perlu ditinjau:** docstring `problems.py`, `anomalies.py`, `scoring.py`, dan `reports.py`.

### 7. Tahap 5 — AI Gateway Penuh, Growth, Bank Pack, Retensi & Kepatuhan PDP
- **Migrasi `0007`:** tabel `jobs`, fungsi `list_business_ids()` (SECURITY DEFINER, hanya id dan zona waktu), indeks unik satu kartu aksi per masalah, dan FK `ON DELETE SET NULL` pada `import_rows`/`daily_recaps`/`transaction_items` (tanpa itu hapus akun gagal bila ada data impor; ditemukan oleh tes).
- **Endpoint baru:** `POST /action-plan/generate`, `GET|PATCH /action-cards`, `POST /ai/consult`, `GET /ai/consult/history`, `POST /growth/plan`, `GET /reports/bank-pack`, `POST /me/export`, `DELETE /me`, `GET /jobs/{id}` dan `/jobs/{id}/download`.
- **AI Gateway:** Tugas 3 (kartu aksi), 4 (konsultasi), dan 5 (growth plan) terhubung ke `generate()`. `scope.py` menolak topik di luar cakupan, upaya injeksi prompt, dan permintaan kepastian kredit sebelum model dipanggil. Frasa terlarang ("pasti disetujui", dsb.) dibuang validator. Batas 30 chat dan 100 pindai struk per hari dipasang.
- **Enkripsi AES-256-GCM** (`app/core/crypto.py`): `receipts.ocr_json`, `import_rows.description`, `chat_messages.content`, gambar struk, dan berkas ekspor; AAD = id usaha, `kid` mendukung rotasi kunci. `DATA_ENCRYPTION_KEY` wajib diatur. Data lama: `uv run python -m scripts.encrypt_existing`.
- **Job latar:** worker `uv run arq app.workers.arq_worker.WorkerSettings` (Redis). Hitung ulang 5 detik setelah penulisan (digabung per usaha), malam 02:00 lokal, retensi 03:00 lokal (gambar struk 30 hari, chat 90 hari, ekspor kedaluwarsa), snapshot skor bulanan pada hari terakhir bulan. Set `BACKGROUND_JOBS=true` di lingkungan yang menjalankan worker; tanpa itu, semuanya berjalan lazy atau di proses API.
- **Kepatuhan PDP:** `POST /me/export` (JSON terdekripsi, tautan 24 jam), `DELETE /me` (verifikasi sandi dengan kunci akun, akun langsung nonaktif, data dihapus permanen oleh job). Gambar struk disimpan terenkripsi lewat `app/core/storage.py` (adaptor `local`; S3 belum ada).
- **Uji keamanan:** 40 prompt penolakan, 30 pertanyaan sah, 26 upaya injeksi, dan 300 skenario validator numerik di `tests/unit/test_ai_security.py`.
- **Catatan:** `ruff format` dijalankan pada folder `app/`, sehingga beberapa berkas lama berubah format saja.

### 8. Tahap 6 — Hardening, Kepatuhan, Load Test & Gate Rilis
- **Migrasi `0008`:** `audit_logs` append-only (role aplikasi hanya INSERT dan SELECT), IP terpotong (/24 dan /48), `user_id` menjadi NULL saat akun dihapus. Tercatat: register, login (berhasil, gagal, terkunci), perubahan persetujuan, permintaan dan unduhan ekspor, permintaan dan eksekusi hapus akun, pembacaan Bank Pack.
- **Hardening:** header keamanan di semua respons (HSTS, `no-store`, `nosniff`, `X-Frame-Options`); penyamaran email, nomor telepon, dan deretan 10 digit atau lebih sebelum teks pengguna dikirim ke AI; penyaring Sentry (`SENTRY_DSN` opsional) yang membuang isi permintaan, header rahasia, dan identitas; teks disclaimer baku di `app/core/copy.py` (kini juga ada di respons `/diagnosis` dan Bank Pack); kolam koneksi DB dapat diatur (`DB_POOL_SIZE`, `DB_MAX_OVERFLOW`); `deploy/nginx-tls.conf.example` (hanya TLS 1.3).
- **Daftar periksa UU PDP:** `tests/integration/test_pdp_checklist.py`, satu tes per item `PDP-01`..`PDP-10` (PDP-05 sebagian: header dan konfigurasi; pemindaian TLS dilakukan di staging).
- **Uji beban K2:** `scripts/perf_seed.py` (50 usaha × 10.000 transaksi) dan `tests/k6/core_api.js` (50 VU, 5 menit, 13 endpoint inti termasuk penulisan; AI dan PDF dikecualikan). Hasil di `perf/`.
- **Q-06 dan Q-08 sisi server:** 20 struk dengan perintah tersembunyi tidak pernah sampai ke prompt AI; sinkron putus-nyambung (batch 100, antrean 500 dikirim dua kali, token kedaluwarsa) tanpa data ganda.
- **Pembekuan RC:** `contracts/config.freeze.json` (sidik jari `scoring_config`, `rule_config`, prompt, kontrak AI, 41 golden). Perubahan berikutnya menggagalkan CI sampai dibekukan ulang dengan sengaja (`uv run python -m scripts.freeze_config --write --rc <versi>`).
- **Gate:** `uv run python -m scripts.gate_report` menghasilkan `GATE_REPORT.md`. K1, K3, K4, K8, K9 ditandai tidak dapat diukur dari backend.

---

## Panduan Tahapan Selanjutnya

Lihat dokumen khusus panduan eksekusi AI: [TAHAPAN_SELANJUTNYA_AI.md](TAHAPAN_SELANJUTNYA_AI.md).
