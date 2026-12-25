# Tahapan Pengerjaan Backend Selanjutnya (Panduan Eksekusi AI)

Dokumen ini menjadi acuan langkah demi langkah bagi AI/developer untuk melanjutkan pengerjaan backend BussnApp dari **Tahap 3 sampai Tahap 6**, mengacu pada [PRD_Teknis_BussnApp_Fix.md](PRD_Teknis_BussnApp_Fix.md) dan status terkini di [PROGRESS_BACKEND.md](PROGRESS_BACKEND.md).

---

## Aturan Wajib di Setiap Tahap

1. **Isolasi Tenant & DB:**
   - Tabel usaha hanya diakses lewat `tenant_session(business_id)` di `backend/app/core/db.py` (role `bussn_app`, RLS aktif).
   - Jangan gunakan `MIGRATOR_DATABASE_URL` di kode aplikasi.
   - Migrasi Alembic **hanya maju** (`downgrade` melempar `NotImplementedError`). Dalam `op.execute()`, tulis `\\:` untuk titik dua literal dan hindari `:kata` di komentar SQL.
2. **Rule Engine Murni (`backend/app/rule_engine/`):**
   - Wajib Python murni memakai `Decimal` (tanpa `float`, tanpa akses DB/network).
   - Semua angka laporan, skor, indikator, runway, break-even, prioritas masalah, dan proyeksi modal dihitung di sini.
3. **Contract-First:**
   - Setiap perubahan router/skema Pydantic wajib diikuti ekspor ulang kontrak dari folder `backend/`:
     ```powershell
     uv run python -m scripts.export_openapi
     ```
4. **Verifikasi Wajib Setelah Setiap Tahap:**
   - `uv run ruff check .` → `All checks passed!`
   - `uv run pytest -q -m "not integration"` → seluruh unit & contract test hijau.
   - Jika PostgreSQL/Docker aktif: `uv run alembic upgrade head` lalu `uv run pytest -q`.

---

## Tahap 3 — Rule Engine Inti & Laporan Keuangan (Sprint 2 · Minggu 3)

**Target:** Seluruh rumus laporan, 7 indikator, Runway, Break-even, Skor Kesiapan 0–100, confidence `K`, dan endpoint laporan/diagnosis hidup + teruji oleh golden dataset 1–20.

### Langkah Pengerjaan
1. **Migrasi DB (`0005_rule_engine_reports.py`):**
   - Buat tabel `score_runs`, `score_snapshots`, `rule_config` (seed `R01`–`R11`, `A01`, `A02` sesuai PRD 3.8–3.9) dengan RLS `tenant_isolation` pada tabel bertenant (`score_runs`, `score_snapshots`), trigger `updated_at`, dan hak akses `bussn_app`.
2. **Rule Engine Murni (`backend/app/rule_engine/`):**
   - `reports.py`: hitung Laba Rugi (`omzet`, `hpp`, `hpp_method` katalog ≥ 60% vs pembelian, `laba_kotor`, `opex_by_category`, `laba_operasional`, `gm`, `nm`), Arus Kas (`kas_masuk`, `kas_keluar`, `arus_bersih`, `saldo_akhir`, `burn_bulanan`, `runway_bulan`), Neraca (`aset` kas+stok+tetap, `utang`, `modal`), dan Tren (`30d`/`3m`/`6m`/`1y` dengan granularitas harian/mingguan/bulanan).
   - `scoring.py`: hitung 7 indikator (PRD 3.7), normalisasi bobot aktif dari `scoring_config`, skor kesiapan 0–100, `is_provisional`, confidence `K` (`Rendah`/`Sedang`/`Tinggi`), dan Break-even (`be_omzet`, `margin_kontribusi`).
3. **Endpoint REST (`app/api/reports.py`, `app/api/diagnosis.py`):**
   - `GET /api/v1/reports/profit-loss?from=&to=`
   - `GET /api/v1/reports/cash-flow?from=&to=`
   - `GET /api/v1/reports/balance-sheet?as_of=`
   - `GET /api/v1/reports/trends?range=30d|3m|6m|1y`
   - `GET /api/v1/diagnosis` (hitung atau ambil run terbaru sesuai `data_version`, simpan ke `score_runs`)
   - `GET /api/v1/diagnosis/history?months=12`
4. **Golden Test & Kerangka AI Gateway:**
   - Tambahkan `backend/tests/golden/` (dataset 1–20 + test runner).
   - Buat JSON Schema 5 tugas AI di `contracts/ai/` dan kerangka `backend/app/ai_gateway/gateway.py` (cek persetujuan `ai_processing`, batas 30 chat & 100 scan/hari, amplop galat `AI_CONSENT_REQUIRED`, `AI_RATE_LIMIT`).
   - Ekspor ulang `contracts/openapi.json` (bekukan Gelombang 2 & 3).

---

## Tahap 4 — Masalah (`R01`–`R11`), Anomali (`A01`–`A02`), Gerbang & AI Gateway Inti (Sprint 2 · Minggu 4)

**Target:** Deteksi masalah & anomali otomatis, Gerbang Kesiapan, Proyeksi Modal, 40/40 golden test hijau (`K7`), serta endpoint `/ai/narrative` aktif dengan validator & fallback.

### Langkah Pengerjaan
1. **Migrasi DB (`0006_problems_anomalies_growth.py`):**
   - Buat tabel `problems`, `anomalies`, `action_cards`, `growth_plans`, `chat_messages` (dengan RLS `tenant_isolation` dan trigger `updated_at`).
2. **Rule Engine Masalah, Anomali & Proyeksi (`backend/app/rule_engine/`):**
   - `problems.py`: evaluasi rule `R01`–`R11`, hitung skor `Dampak × Kemudahan`, peringkat prioritas.
   - `anomalies.py`: evaluasi `A01` (lonjakan pengeluaran kategori 7 hari vs rata-rata 4 minggu, `hari_data >= 21`) dan `A02` (kenaikan harga bahan ≥ 15%/30% dari median 3 pembelian terakhir). Integrasikan pemicu `A02` ke `POST /receipts/{id}/confirm`.
   - `growth.py`: hitung `MK_min`, `MK_max`, `kebutuhan_min/maks`, `payback_min/maks`, dan evaluasi Gerbang Kesiapan (`/diagnosis/gate`).
3. **Endpoint REST (`app/api/diagnosis.py`, `app/api/growth.py`):**
   - `GET /api/v1/diagnosis/gate`
   - `GET /api/v1/problems?status=` dan `PATCH /api/v1/problems/{id}`
   - `GET /api/v1/anomalies?status=` dan `PATCH /api/v1/anomalies/{id}` (`wajar` / `salah_catat`)
   - `POST /api/v1/growth/projection`
4. **FactsBuilder & AI Gateway Inti (`backend/app/ai_gateway/`):**
   - `facts_builder.py`: bangun JSON `facts` berformat Indonesia (`value` + `display`) bebas PII (G9) untuk Tugas 2–5, beserta fixture di `contracts/ai/fixtures/`.
   - `gateway.py`: implementasi `generate()`, validasi JSON Schema + 1× repair, validator numerik (`G2`), `fact_refs` (`G4`), fallback deterministik (`G7`), cache berbasis `data_version` (`G8`), dan pencatatan ke `ai_events`.
   - `POST /api/v1/ai/narrative` (Tugas 2).
5. **Verifikasi:**
   - Lengkapi golden dataset 21–40 (target 40/40 hijau).
   - Unit test validator AI Gateway, `FactsBuilder`, rule `R01`–`R11`, dan `A01`–`A02`.

---

## Tahap 5 — AI Gateway Penuh, Action Plan, Growth Plan, Bank Pack & Retensi (Sprint 3 · Minggu 5)

**Target:** Seluruh fitur `A-01`–`F-05` lengkap secara fungsional di backend, termasuk background job retensi, ekspor data, dan hapus akun (UU PDP).

### Langkah Pengerjaan
1. **Endpoint Action Plan, Chat, Growth Plan & Bank Pack:**
   - `POST /api/v1/action-plan/generate`, `GET /api/v1/action-cards`, `PATCH /api/v1/action-cards/{id}` (Tugas 3: peringkat & target tanggal dari kode, teks dari AI).
   - `POST /api/v1/ai/consult`, `GET /api/v1/ai/consult/history` (Tugas 4: riwayat 6 giliran, batas 30 pesan/hari).
   - `POST /api/v1/growth/plan` (Tugas 5).
   - `GET /api/v1/reports/bank-pack?from=&to=` (agregasi payload lengkap untuk generator PDF di Flutter).
2. **Background Jobs (`arq` + Redis) & Kepatuhan PDP (`backend/app/workers/`):**
   - Job hitung ulang Rule Engine tertunda 5 detik setiap `data_version` naik + job snapshot bulanan (23:59 akhir bulan) + job malam (02:00).
   - Job retensi: hapus gambar struk 30 hari setelah konfirmasi (`image_deleted_at`), hapus `chat_messages` > 90 hari.
   - Endpoint & job akun: `POST /api/v1/me/export`, `DELETE /api/v1/me` (verifikasi password), `GET /api/v1/jobs/{id}`.
3. **Enkripsi Kolom Sensitif (PRD 5.1):**
   - Enkripsi AES-256-GCM tingkat aplikasi untuk `receipts.ocr_json`, `import_rows.description`, dan `chat_messages.content` memakai kunci dari environment/secret manager.
4. **Verifikasi:**
   - Ekspor `contracts/openapi.json`.
   - Uji keamanan prompt (G5/G6) dan skenario validator numerik (G2) di CI.

---

## Tahap 6 — Hardening `K1`–`K9`, Load Test & Gate Rilis (Sprint 3 · Minggu 6)

**Target:** Build Release Candidate (RC) memenuhi seluruh Gate Rilis PRD 8.3 (`K1`–`K9`) tanpa blocker P0/P1.

### Langkah Pengerjaan
1. **Tuning Performa & Load Test (`K2`):**
   - Skrip k6 (50 pengguna konkuren, 5 menit, 10.000 transaksi per usaha) pada endpoint baca laporan, diagnosis, dan input transaksi.
   - Tuning indeks PostgreSQL jika p95 melebihi target (`< 1,5` detik untuk laporan, `< 3` detik untuk OCR).
2. **Kepatuhan UU PDP 10/10 (`K6`, PRD 8.2):**
   - Verifikasi `audit_logs`, `consents` append-only, enkripsi kolom sensitif, alur ekspor & hapus akun, dan pembatasan PII di `ai_events`/prompt.
3. **Finalisasi Gate Rilis (`K1`–`K9`):**
   - Bekukan versi `scoring_config` dan `rule_config`.
   - Jalankan seluruh suite: `ruff check .`, `pytest -q` (unit + contract + golden 40/40 + integration RLS), dan audit respons AI (`K5`).
   - Buat tag RC setelah seluruh CI dan checklist hijau.
