# Dokumen Serah Terima ke Tim Backend — BussnApp (Versi Beta/Demo)

Dokumen ini menjadi panduan serah terima dari implementasi **Task 5 (versi beta/demo)** di `frontend/` kepada tim backend agar integrasi API dapat dilakukan **tanpa mengubah kode layar (`lib/screens/`)**.

---

## 1. Arsitektur Lapisan Frontend

Seluruh layar di `frontend/lib/screens/` hanya berinteraksi dengan `bussnAppProvider` ([app_providers.dart](file:///d:/BussnApp/frontend/lib/state/app_providers.dart)), dan `BussnAppController` **hanya memanggil 7 antarmuka abstrak** di `frontend/lib/domain/repositories/`.

```text
lib/screens/* (UI Flutter)
   ↓ ref.watch / ref.read
lib/state/app_providers.dart (Riverpod Notifier + 7 Repository Providers)
   ↓ abstract interface class
lib/domain/repositories/* (Kontrak per fitur)
   ↑ diimplementasikan saat ini oleh:
lib/data/demo/* (DemoLocalStore SharedPreferences JSON + tiruan OCR/AI/PDF)
   ↑ nantinya diganti tim backend menjadi:
lib/data/remote/* (HTTP/REST/GraphQL API Client)
```

### Cara Mengganti Implementasi Demo ke Backend Nyata
Tim backend cukup membuat kelas implementasi baru untuk masing-masing 7 antarmuka, lalu mengganti binding pada 7 provider berikut di [app_providers.dart](file:///d:/BussnApp/frontend/lib/state/app_providers.dart) (atau lewat `ProviderScope(overrides: [...])`):
1. `authProfileRepositoryProvider`
2. `transactionRepositoryProvider`
3. `receiptRepositoryProvider`
4. `catalogStockRepositoryProvider`
5. `reportRepositoryProvider`
6. `diagnosisRepositoryProvider`
7. `aiChatRepositoryProvider`

---

## 2. Daftar Antarmuka Repository & Data yang Dibutuhkan

Semua model domain tersedia beserta serialisasi JSON di [app_models.dart](file:///d:/BussnApp/frontend/lib/domain/models/app_models.dart).

### 2.1 `AuthProfileRepository`
File: [auth_profile_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/auth_profile_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `loadAuth()` | — | `AuthStateData` | Cek sesi/token aktif (`GET /auth/me`) |
| `login(email, password)` | `email`, `password` | `AuthActionResult` (`success`, `locked`, `needsSetup`, `errorMessage`) | `POST /auth/login` + rate-limit kunci 15 menit setelah 5x gagal |
| `register(name, email, password, aiConsent)` | `name`, `email`, `password`, `aiConsent` | `AuthActionResult` | `POST /auth/register` (simpan 2 persetujuan UU PDP terpisah) |
| `logout()` | — | `void` | `POST /auth/logout` + hapus token |
| `deleteAccount()` | — | `void` | `DELETE /account` (penghapusan akun & data pengguna) |
| `loadProfile()` / `saveProfile(profile, markSetupComplete)` | `BusinessProfileData` | `BusinessProfileData` | `GET /business/profile`, `PUT /business/profile` (nama, jenis, lama, karyawan, NIB, pemisahan rekening, kas/modal/aset/utang/stok awal) |
| `loadPreferences()` / `setAiConsent` / `setReduceMotion` / `setOfflinePreview` / `setScenario` / `toggleDayOneStep` | flag preferensi | `AppPreferencesData` | `PUT /user/preferences` (izin AI wajib disinkronkan ke server) |
| `resetDemoData()` | — | `void` | Khusus mode demo (dihapus/disembunyikan pada rilis produksi) |

### 2.2 `TransactionRepository`
File: [transaction_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/transaction_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `getTransactions()` | — | `List<AppTransaction>` | `GET /transactions` (dengan filter jenis, tag `usaha`/`pribadi`/`belum_ditag`, periode) |
| `addTransaction(tx)` | `AppTransaction` | `AppTransaction` | `POST /transactions` |
| `updateTransaction(tx)` | `AppTransaction` | `AppTransaction` | `PUT /transactions/{id}` |
| `deleteTransaction(id)` / `restoreTransaction(tx, idx)` | `id` | `void` | `DELETE /transactions/{id}` (soft-delete untuk Undo) |
| `bulkUpdateTag(ids, tag)` | `Set<String> ids`, `tag` | `int` (jumlah diperbarui) | `PATCH /transactions/bulk-tag` |
| `getTodaySalesTotal()` | — | `int` (Rupiah) | `GET /dashboard/today-sales` |
| `previewDailyRecap(enteredTotal)` / `saveDailyRecap(...)` | `enteredTotal`, `dayLabel`, `channel`, `note` | `DailyRecapSummary` / `AppTransaction` | `POST /transactions/daily-recap` (hitung selisih anti-hitung-dobel di server) |
| `previewCsvImport()` / `commitCsvImport()` | file CSV UTF-8 | `List<CsvRowSample>` / `int` | `POST /imports/csv/preview`, `POST /imports/csv/commit` |

### 2.3 `ReceiptRepository`
File: [receipt_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/receipt_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `scanReceipt({blurry})` | foto struk (saat ini simulasi) | `ReceiptOcrResult` (toko, tanggal, total, item, flag `ragu` per kolom, deteksi duplikat) | `POST /receipts/scan` (OCR + deteksi kualitas foto buram + deteksi struk dobel) |
| `confirmAndSaveReceipt(...)` | hasil koreksi toko, tanggal, total, kategori, tag, daftar item | `ReceiptSaveOutcome` (`transaction`, `receipt`, `updatedStockNames`) | `POST /receipts/confirm` (atomik: simpan transaksi pengeluaran + tambah stok bahan terkait + perbarui harga bahan terakhir) |

### 2.4 `CatalogStockRepository`
File: [catalog_stock_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/catalog_stock_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `getProducts()` / `getProductById(id)` | `id` | `List<ProductItemData>` / `ProductItemData?` | `GET /products` (beserta resep, HPP, dan margin %) |
| `saveProduct(product)` | `ProductItemData` | `ProductItemData` | `POST /products` atau `PUT /products/{id}` |
| `deleteProduct(id)` | `id` | `void` | `DELETE /products/{id}` |
| `getStockItems()` | — | `List<StockItemData>` | `GET /stock` (jumlah, batas tipis, harga terakhir, status `aman`/`tipis`/`minus`) |

### 2.5 `ReportRepository`
File: [report_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/report_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `getAllPeriods()` / `getReport(periodId)` | `periodId` (`des2026`, `nov2026`, `okt2026`, `3bulan`) | `ReportPeriodSample` (Laba Rugi, Arus Kas, Neraca, batang tren) | `GET /reports?period=...` |
| `exportPdf(periodId)` | `periodId` | `PdfExportOutcome` | `POST /reports/pdf` (dokumen PDF wajib menyertakan kalimat disclaimer resmi) |

### 2.6 `DiagnosisRepository`
File: [diagnosis_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/diagnosis_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `getDiagnosis(scenario)` | `DemoScenario` (di produksi: otomatis dari data usaha) | `DiagnosisScenarioSnapshot` (skor 0–100, keyakinan 4 faktor, 7 indikator, titik impas/BEP, daftar masalah, status kunci Growth) | `GET /diagnosis` |
| `getActionPlans()` / `addActionFromProblem(problem)` / `updateActionStatus(id, status)` | `ProblemSample`, `id`, `ActionStatus` | `List<ActionPlanData>` / `ActionPlanData` | `GET /action-plans`, `POST /action-plans`, `PATCH /action-plans/{id}` |
| `getGrowthPlan()` / `saveGrowthPlan(plan)` | `GrowthPlanData` (`goalId`, `capitalRange`) | `GrowthPlanData` | `GET /growth-plan`, `PUT /growth-plan` |

### 2.7 `AiChatRepository`
File: [ai_chat_repository.dart](file:///d:/BussnApp/frontend/lib/domain/repositories/ai_chat_repository.dart)

| Method | Input | Output | Kebutuhan Endpoint Backend |
|---|---|---|---|
| `getMessages()` | — | `List<ChatMessageData>` | `GET /ai/chat/messages` |
| `sendMessage(prompt, scenario)` | `prompt` | `List<ChatMessageData>` | `POST /ai/chat` (wajib cek `aiConsentEnabled == true` di server dan tidak pernah memakai kata terlarang `"layak kredit"`, `"pasti disetujui"`, `"jaminan pinjaman"`) |
| `clearMessages()` | — | `void` | `DELETE /ai/chat/messages` |

---

## 3. Daftar Bagian Tiruan & Hitungan Demo (`DEMO: diganti server`)

Seluruh implementasi tiruan terisolasi di folder `frontend/lib/data/demo/`:

| Bagian Tiruan | Lokasi File | Perilaku di Versi Beta/Demo | Yang Perlu Diganti Tim Backend |
|---|---|---|---|
| **Penyimpanan lokal JSON** | [demo_local_store.dart](file:///d:/BussnApp/frontend/lib/data/demo/demo_local_store.dart) | Menyimpan seluruh state ke `SharedPreferences` (`bussnapp_demo_state_v1`) | Database PostgreSQL/backend + cache offline sinkron |
| **Autentikasi & kunci 5x gagal** | [demo_repositories.dart](file:///d:/BussnApp/frontend/lib/data/demo/demo_repositories.dart) (`DemoAuthProfileRepository`) | Validasi format email/panjang sandi, kunci lokal 5x salah, tanpa token JWT | Auth JWT/OAuth + hashing password + lockout server-side |
| **Hitungan sederhana (`DEMO: diganti server`)** | `demo_local_store.dart`, `demo_repositories.dart`, `app_models.dart` | Omzet hari ini, delta Laba Rugi/Arus Kas/Neraca periode aktif, selisih rekap harian, estimasi HPP/margin resep, penambahan stok dari item struk | Mesin akuntansi & inventori server-side |
| **3 Skenario Skor Tetap** | [demo_scenarios.dart](file:///d:/BussnApp/frontend/lib/data/demo/demo_scenarios.dart) | 3 skenario tetap (`Hari pertama` = 48, `Minggu 3` = 72, `Bulan 3` = 84) dipilih di Profil — **tanpa rumus skor buatan frontend** | Mesin scoring & keyakinan resmi di backend |
| **OCR Struk Tiruan** | `DemoReceiptRepository.scanReceipt` | Jeda 350 ms lalu mengembalikan hasil contoh struk (`2 kolom ragu`), tanpa kamera asli | Upload gambar kamera + layanan OCR + deteksi buram/duplikat |
| **Impor CSV Tiruan** | `DemoTransactionRepository.commitCsvImport` | Jeda 220 ms lalu menambahkan 3 baris mutasi contoh (`belum_ditag`) | Upload file picker CSV + parser/validasi kolom server |
| **Ekspor PDF Bank/Laporan Tiruan** | `DemoReportRepository.exportPdf` | Jeda 420 ms lalu mengembalikan metadata nama file contoh | Generator file PDF asli + share sheet sistem |
| **Chat AI Tiruan** | `DemoAiChatRepository.sendMessage` | Jeda 450 ms lalu mengembalikan jawaban contoh sesuai pertanyaan/skenario aktif | Proxy LLM backend dengan guard izin AI & filter kata terlarang |

---

## 4. Aturan Kepatuhan yang Tetap Wajib Dijaga Backend
1. **Disclaimer wajib** pada respons/tampilan Skor, Growth, dan PDF: `"Skor ini pemandu kesiapan usaha, bukan penilaian kelayakan kredit."`
2. **Kata terlarang mutlak** (termasuk dalam jawaban AI & PDF): `"layak kredit"`, `"pasti disetujui"`, `"jaminan pinjaman"`.
3. **Privasi Izin AI (UU PDP):** Bila `aiConsentEnabled == false`, endpoint AI tidak boleh dipanggil dan fitur AI disembunyikan di UI, sementara pencatatan, laporan, skor, dan Action Plan tetap berjalan penuh.
