# Checklist Real Testing (End-to-End & Produksi) — BussnApp

> Dokumen ini merangkum fitur-fitur **BussnApp** yang **harus diuji secara nyata (real/live)** di luar cakupan `pytest`.

---

## Mengapa `pytest` Saja Belum Cukup?

Berdasarkan struktur proyek dan `GATE_REPORT.md`, suite `pytest` (`unit`, `golden`, `integration`, `contract`) sudah sangat kuat untuk menguji **logika rule engine, perhitungan uang/HPP, skema database/RLS, dan kontrak API**. Namun `pytest` **tidak cukup** karena:

1. **Frontend Flutter (`frontend/`) tidak diuji oleh `pytest`** — termasuk koneksi HTTP asli ke backend (`USE_DEMO=false`), manajemen token di perangkat nyata, navigasi, dan performa UI.
2. **Penyedia AI & OCR di-mock** — `AI_PROVIDER=mock` dipakai saat dev/CI dan unit test mem-patch `httpx.AsyncClient.post`. Latensi, rate limit, kepatuhan JSON LLM asli, dan akurasi OCR pada foto struk Indonesia nyata belum teruji.
3. **Infrastruktur & proses latar belakang** — `test_workers.py` memakai worker `burst=True` in-process (dan di-skip jika Redis mati), bukan proses daemon `arq` terpisah yang berjalan terus-menerus bersama API, Postgres, dan Redis.
4. **Kesenjangan yang tercatat di `GATE_REPORT.md`** — Gate **K1, K3, K4, K8, K9**, audit manual **K5**, dan verifikasi TLS 1.3 **PDP-05** secara eksplisit berstatus *"TIDAK DAPAT DIUKUR DI BACKEND"*.

---

## Daftar Fitur yang Perlu Diuji Secara Real

### 1. Integrasi Frontend Flutter ↔ Backend API Nyata (`USE_DEMO=false`)
Saat ini `frontend/lib/data/remote/api_client.dart` memakai default `USE_DEMO=true`, dan `frontend/integration_test/app_test.dart` hanya menguji alur demo dengan `SharedPreferences.setMockInitialValues`.
- [ ] **Jalankan app dengan backend lokal/staging**: build/run Flutter dengan `--dart-define=USE_DEMO=false --dart-define=API_URL=...` di Android, Web (Chrome), dan Windows.
- [ ] **Alur Auth & Session Nyata (`/api/v1/auth/*`)**:
  - Register akun baru + persetujuan consent UU PDP, login, auto-refresh token saat `access_token` kedaluwarsa (15 menit), dan logout.
  - Uji kondisi token invalid/revoked (memastikan user diarahkan kembali ke `/login` tanpa loop).
- [ ] **Onboarding & Profil Usaha (`/api/v1/business/*`)**:
  - Pengisian setup awal usaha (`setup_screen.dart` / `onboarding_screen.dart`) hingga tersimpan di PostgreSQL dan memicu perhitungan diagnosis awal.
- [ ] **CORS & Jaringan Nyata**:
  - Uji akses dari Flutter Web (`localhost` / domain staging) dan perangkat Android fisik (bukan hanya emulator `10.0.2.2`).

### 2. Pemindaian Struk & OCR Nyata (`/api/v1/receipts/scan` & `confirm`)
Saat ini `ScanReceiptScreen` masih menggunakan kamera tiruan dan backend OCR belum diukur dengan penyedia asli (`K1`, `K4`).
- [ ] **Kamera & Galeri Perangkat Asli**:
  - Pengambilan foto struk lewat kamera HP (pencahayaan redup, miring, struk termal panjang/pudar, dan upload gambar dari galeri).
- [ ] **Akurasi & Latensi Provider OCR Asli (Gate K1 & K4)**:
  - Uji minimal **150 struk belanja Indonesia asli** (minimarket, pasar/nota tulis tangan jika didukung, toko bahan baku) menggunakan provider OCR/Vision sungguhan.
  - Catat metrik `ocr_latency_ms` dan verifikasi timeout 6 detik (`OCR_TIMEOUT_SECONDS = 6.0`) serta fallback jika penyedia lambat/gagal.
- [ ] **Validasi Kolom Kuning & Konfirmasi (`receipt_confirm_screen.dart`)**:
  - Pastikan field dengan confidence `< 0.80` (`YELLOW_CONFIDENCE_THRESHOLD`) atau selisih total (`total_mismatch`) benar-benar ditandai kuning di UI, bisa dikoreksi manual, lalu saat disimpan (`confirm`) **stok katalog & transaksi pengeluaran otomatis bertambah**.
- [ ] **Penyimpanan Gambar Terenkripsi (`storage.py`)**:
  - Verifikasi file gambar struk tersimpan di `STORAGE_DIR` (atau S3/GCS di produksi) dalam keadaan terenkripsi dan bisa diunduh/didekripsi kembali oleh pemilik bisnis yang sah saja.

### 3. AI Gateway dengan LLM Asli (`AI_PROVIDER=openai` / `gemini`)
Di `pytest`, `OpenAIProvider` dan `GeminiProvider` hanya diuji dengan mock HTTP.
- [ ] **Koneksi & Output Nyata untuk 4 Tugas AI**:
  - Uji endpoint `/api/v1/ai/*`, `/api/v1/action-plan/*`, dan `/api/v1/growth/*` (`narrative.v1`, `action_plan.v1`, `consult.v1`, `growth_plan.v1`) dengan API key OpenAI/Gemini asli.
- [ ] **Kepatuhan Format JSON & Guardrail Angka**:
  - Verifikasi LLM asli tidak mengarang angka di luar `facts_builder`, dan mekanisme `repair` + fallback template bekerja saat LLM mengembalikan JSON rusak atau melanggar skema.
- [ ] **Audit Manual Respons AI (Gate K5)**:
  - Lakukan review manusia terhadap minimal 50 respons AI/minggu untuk mengecek relevansi bahasa Indonesia untuk UMKM, nada, dan tidak adanya halusinasi saran finansial berbahaya.
- [ ] **Penanganan Error Penyedia & Rate Limit**:
  - Simulasikan kuota habis / API key salah / timeout jaringan untuk memastikan backend tetap stabil dan tidak mengembalikan `500` mentah ke pengguna.

### 4. Pencatatan Transaksi, Katalog, Stok & Impor CSV Nyata
- [ ] **Penjualan Cepat & Pengeluaran Manual (`quick_sale_screen.dart`, `manual_expense_screen.dart`)**:
  - Catat transaksi beruntun, cek konsistensi saldo, HPP, dan pengurangan/penambahan stok di `catalog_screen.dart` & `stock_screen.dart`.
- [ ] **Impor Mutasi Bank CSV (`/api/v1/imports/*`, `csv_import_screen.dart`)**:
  - Uji dengan file CSV mutasi bank Indonesia asli (format BCA, BRI, Mandiri, BNI) dengan karakter khusus, ribuan/koma, dan baris duplikat.
  - Pastikan proses `preview` → pemilihan `create`/`skip` → `commit` sesuai dengan saldo dan tidak membuat transaksi ganda.

### 5. Sinkronisasi Offline & Konflik (`/api/v1/sync/batch` & `/sync/changes`)
- [ ] **Mode Pesawat / Putus Jaringan**:
  - Catat beberapa transaksi di aplikasi saat offline, lalu nyalakan internet kembali.
  - Pastikan antrean terkirim ke `/sync/batch`, `client_uuid` mencegah duplikasi jika retry terjadi, dan `data_version` / cursor sinkron di perangkat lain.

### 6. Laporan Keuangan, Ekspor PDF, & Bank Pack (`/api/v1/reports/*`)
Saat ini `ReportPdfPreviewScreen` masih menampilkan pesan *"PDF tiruan siap"*.
- [ ] **Generasi & Pratinjau PDF Nyata**:
  - Uji pembuatan PDF laporan Laba Rugi, Arus Kas, Neraca, dan Bank Pack di perangkat Android/Web/Windows (layout tidak terpotong, angka format Rupiah rapi, bisa di-share/simpan ke penyimpanan HP).
- [ ] **Konsistensi Data Laporan vs UI**:
  - Bandingkan angka omzet, HPP, OPEX, laba operasional, skor kesehatan, dan grafik tren (`trend_chart_preview.dart`) antara respons API dan tampilan chart/PDF di Flutter.

### 7. Background Worker (`arq`), Redis & Job Asinkron (`/api/v1/jobs/*`)
- [ ] **Worker Daemon Terpisah (`BACKGROUND_JOBS=true`)**:
  - Jalankan `python -m arq app.workers.arq_worker.WorkerSettings` sebagai proses terpisah (bukan `burst=True` seperti di `test_workers.py`).
  - Uji penulisan transaksi bertubi-tubi untuk memastikan `schedule_recompute` melakukan debounce (~5 detik) dan skor/diagnosis terhitung di latar belakang.
- [ ] **Ekspor Data & Hapus Akun Asinkron (`/api/v1/me/export`, delete account)**:
  - Pastikan job berpindah dari `queued` → `done`, link unduhan berfungsi, dan data terhapus sesuai aturan retensi/UU PDP.
- [ ] **Ketahanan Saat Redis Mati**:
  - Matikan Redis saat API berjalan; pastikan pencatatan transaksi user **tidak gagal** dan sistem tetap bisa melayani request.

### 8. Keamanan, Kepatuhan UU PDP, Performa & Observabilitas (Staging/Produksi)
- [ ] **TLS 1.3 & Security Headers (Gate K6 / PDP-05)**:
  - Pemindaian SSL/TLS pada domain staging/produksi (`TLS 1.3` aktif, sertifikat valid, `SecurityHeadersMiddleware` terpasang).
- [ ] **Performa & Frame Rate Flutter (Gate K3)**:
  - Profiling aplikasi Flutter di perangkat Android kelas menengah/bawah (cek jank/frame drop saat scroll transaksi panjang, render chart `fl_chart`, dan animasi `flutter_animate`).
- [ ] **Observabilitas Sentry (Gate K8)**:
  - Isi `SENTRY_DSN` di staging, picu error uji coba di backend & frontend, pastikan stacktrace terkirim tanpa membocorkan PII/data keuangan sensitif, dan pantau *crash-free sessions*.
- [ ] **Uji Usabilitas dengan Pengguna Nyata (Gate K9)**:
  - Uji langsung bersama minimal **5 pelaku UMKM** untuk alur inti: daftar → catat transaksi/scan struk → baca skor diagnosis → lihat Action Plan. Catat titik kebingungan UI atau istilah keuangan.
