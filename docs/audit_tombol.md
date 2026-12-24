# Audit Layar, Tombol, dan Rute BussnApp (Task 5 — Diperbarui Setelah Tahap C)

Dokumen ini mencatat hasil audit seluruh **22 layar (24 rute)** dan 96 elemen interaktif di `frontend/lib/`, beserta pembaruan status setelah seluruh perbaikan **Tahap B (Riverpod + 7 Antarmuka Repository + Penyimpanan Lokal JSON)** dan **Tahap C (Penyambungan Semua Layar)** selesai dijalankan.

---

## Ringkasan Perbandingan Sebelum vs Sesudah Perbaikan

| Status Elemen | Audit Awal (Tahap A) | Setelah Perbaikan (Tahap C) |
|---|---:|---:|
| **`jalan`** | 59 | **96** |
| **`mati`** | 25 | **0** |
| **`salah arah`** | 12 | **0** |
| **Total elemen diaudit** | **96** | **96** |

> **Verifikasi kriteria wajib Task 5:**
> - Tidak ada tombol `mati` maupun `salah arah` yang tersisa (0/96).
> - Label **"Mode demo"**, tombol **"Reset data demo"**, dan **pemilih 3 skenario tetap** (`Hari pertama`, `Minggu 3`, `Bulan 3`) sudah tersedia dan berfungsi di Profil.
> - Seluruh layar hanya memanggil 7 antarmuka di `lib/domain/repositories/` melalui Riverpod (`lib/state/app_providers.dart`).

---

## Daftar Status Akhir per Layar (Semua 22 Layar / 24 Rute)

### 1. Splash (`/splash` — `splash_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Timer otomatis & Tombol `Mulai` | Cek sesi login lokal → `/beranda` (sudah setup), `/setup` (belum setup), atau `/onboarding` | `jalan` | Terhubung ke `bussnAppProvider.auth`. |

### 2. Onboarding (`/onboarding` — `onboarding_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| `Lewati`, `PageView` 3 slide, `Kembali`, `Lanjut` / `Mulai sekarang` | Navigasi 3 slide dan menuju `/login` | `jalan` | Semua tombol dan animasi berfungsi penuh. |

### 3. Login (`/login` — `login_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Chip `Normal` / `Galat` / `Terkunci` & `Lihat`/`Tutup` sandi | Pratinjau keadaan & toggle visibilitas kata sandi | `jalan` | Berfungsi. |
| Tombol `Masuk` / `Coba masuk lagi` | Validasi jelas via `AuthProfileRepository.login`, simpan sesi lokal, arahkan ke `/beranda` (atau `/setup` bila belum setup), lockout setelah 5x salah | `jalan` | Diperbaiki dari `salah arah` → memanggil `login()` & mengarah tepat sesuai status setup. |
| Tautan `Daftar` | Buka `/daftar` | `jalan` | Berfungsi. |

### 4. Daftar (`/daftar` — `register_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Panah kembali `AuthFloralHeader` | Kembali ke `/login` dengan guard `canPop()` | `jalan` | Diperbaiki dari `salah arah` → `canPop() ? pop() : go('/login')`. |
| Checkbox 1 (Wajib), Checkbox 2 (Opsional Izin AI), & `Daftar sekarang` | Validasi form jelas, simpan akun & status Izin AI lokal, lanjut `/setup` | `jalan` | Diperbaiki dari `mati` → tersimpan lewat `AuthProfileRepository.register`. |
| Tautan `Masuk` | Kembali ke `/login` | `jalan` | Berfungsi. |

### 5. Profil Usaha & Setup Awal (`/setup` — `setup_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Panah kembali, `Kembali`, `Lanjut`, & validasi langkah 3 | Mengisi data awal + validasi nama usaha tidak boleh kosong | `jalan` | Diperbaiki dari `mati` → validasi nama usaha aktif & terisi dari profil lokal. |
| `Lewati` (langkah 4–5) & `Buka Beranda` / `Simpan Profil` | Simpan profil usaha ke `AuthProfileRepository.saveProfile`; kembali ke `/profil` pada `mode=edit` atau ke `/beranda` pada setup awal | `jalan` | Diperbaiki dari `mati`/`salah arah` → data tampil di Profil & Beranda, dan mode edit kembali ke `/profil`. |

### 6. Beranda (`/beranda` — `home_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Header nama pemilik, nama usaha, & Avatar | Membaca profil tersimpan & buka `/profil` | `jalan` | Terhubung ke `auth` & `profile`. |
| Chip `Isi` / `Hari ke-1` / `Memuat` & `Galeri` | Pratinjau keadaan Beranda (selaras skenario `Hari pertama`) & buka `/galeri` | `jalan` | Berfungsi. |
| Kartu Skor (`ScoreGauge`, `ConfidenceBadge`) & `Cek Detail Kesiapan` | Menampilkan skor skenario aktif & buka `/diagnosis` | `jalan` | Diperbaiki dari `mati` → `Cek Detail Kesiapan` membuka `/diagnosis`. |
| Kartu `Omzet hari ini` & `Streak catat` | Menampilkan total omzet hari ini yang berubah otomatis saat penjualan dicatat | `jalan` | Diperbaiki dari `mati` → membaca `todaySalesTotal` secara reaktif. |
| 4 Pintasan (`Foto Struk`, `Catat Cepat`, `Transaksi`, `Katalog & Stok`) & Sheet Catat 5 menu | Membuka masing-masing alur Catat/Data | `jalan` | Berfungsi. |
| `Jadikan langkah` pada `ProblemCard` & ceklis Hari ke-1 | Menambah masalah ke Action Plan lokal & membuka `/action-plan`; ceklis tersimpan lokal | `jalan` | Diperbaiki dari `mati` → memanggil `addActionFromProblem` & `toggleDayOneStep`. |
| Navigasi bawah 5 menu | Pindah antar `Beranda`, `Laporan`, `Catat`, `Diagnosis`, `Profil` | `jalan` | Semua 5 menu terhubung penuh. |

### 7. Kamera Tiruan Scan Struk (`/catat/scan` — `scan_receipt_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Panah kembali, lampu kilat, `Cek mode buram`, `Isi manual` | Kontrol kamera tiruan & navigasi aman | `jalan` | Berfungsi. |
| `Galeri`, tombol rana, & `Ambil Foto & Pindai Struk` | Memanggil `ReceiptRepository.scanReceipt` (OCR tiruan berjeda) lalu menuju `/catat/konfirmasi` membawa hasil OCR | `jalan` | Terhubung ke repository OCR tiruan. |

### 8. Konfirmasi Struk (`/catat/konfirmasi` — `receipt_confirm_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| 3 kolom `YellowField` (koreksi teks + `Sudah benar`), kategori, `TagChip`, dialog belum dicek & struk dobel | Menangkap teks koreksi, ubah status ragu → sudah dicek | `jalan` | Diperbaiki dari `mati` → seluruh perubahan teks di `YellowField` diteruskan saat simpan. |
| `Simpan (2 perlu dicek)` / `Simpan Struk` | Memanggil `ReceiptRepository.confirmAndSaveReceipt` → simpan transaksi pengeluaran + **menambah stok bahan baku** | `jalan` | Diperbaiki dari `mati` → transaksi masuk `/transaksi`, laporan terbarui, dan stok bahan bertambah + tampil info bahan yang bertambah. |
| Layar Sukses (`Lihat Stok Bahan`, `Kembali ke Beranda`, `Foto struk lagi`) | Navigasi bersih tanpa menumpuk/memutus rute | `jalan` | Memakai `push('/stok')`, `go('/beranda')`, dan `pushReplacement('/catat/scan')`. |

### 9. Penjualan Cepat (`/catat/penjualan` — `quick_sale_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Keypad 4×3, `Reset`, metode bayar, preset, & `Catat Rp...` | Menyimpan penjualan ke `TransactionRepository` → muncul di Transaksi, Beranda, & Laporan | `jalan` | Diperbaiki dari `mati` → tersimpan lokal & memperbarui semua layar terkait. |

### 10. Pengeluaran Manual (`/catat/pengeluaran` — `manual_expense_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| `MoneyField` (validasi > Rp0), tanggal, 10 kategori, `TagChip`, catatan, & `Simpan Pengeluaran` | Menyimpan pengeluaran ke `TransactionRepository` → muncul di Transaksi & Laporan | `jalan` | Diperbaiki dari `mati` → tersimpan lokal & memperbarui Laporan. |

### 11. Rekap Harian (`/catat/rekap` — `daily_recap_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Kartu anti-ganda & `Simpan Rekap Harian` | Menghitung selisih positif dari omzet hari ini (`DEMO: diganti server`) & simpan ke `TransactionRepository` | `jalan` | Diperbaiki dari `mati` → pratinjau selisih dinamis & tersimpan lokal. |

### 12. Impor Mutasi CSV (`/catat/csv` — `csv_import_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Pengalih `Pratinjau CSV` / `Galat format` / `Kosong` & `Impor 3 baris belum tercatat` | Menambahkan 3 baris mutasi `belum_ditag` lewat `TransactionRepository.commitCsvImport` | `jalan` | Diperbaiki dari `mati` → baris CSV benar-benar masuk daftar transaksi lokal. |
| `Beri tag massal sekarang` & `Kembali ke Beranda` | Membuka `/transaksi?tagMassal=1` dengan tombol kembali aman | `jalan` | Diperbaiki dari `salah arah` → memakai `context.push('/transaksi?tagMassal=1')` + fallback tombol kembali di `TransactionsScreen`. |

### 13. Daftar Transaksi (`/transaksi` — `transactions_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Tombol kembali `AppBar`, ikon `+` (Sheet Catat), ikon CSV, filter | Navigasi kembali selalu aman (fallback `/beranda`) & filter persisten | `jalan` | Diperbaiki dari `salah arah` → tidak pernah buntu. |
| Ketuk item transaksi (mode normal) | Membuka sheet **Ubah & Hapus Transaksi** dengan validasi form jelas | `jalan` | Diperbaiki dari `mati` → transaksi bisa diubah judul/nominal/tag atau dihapus. |
| Geser hapus (`Dismissible` + `Urungkan`) & `Tag massal` | Hapus optimistis sinkron + restore & update tag persisten lokal | `jalan` | Diperbaiki dari `mati` → bertahan saat keluar layar & memperbarui Beranda/Laporan. |

### 14. Katalog & Resep (`/katalog` — `catalog_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Daftar produk, filter, `Cek Stok`, `Tambah Produk` | Membaca produk lokal; `Tambah Produk` membuka form kosong baru | `jalan` | Diperbaiki dari `salah arah` → `/katalog/form` tanpa `id` membuka mode tambah bersih. |
| Sheet Resep: `Ubah produk & resep` & `Hapus produk` | Membuka `/katalog/form?id=<id>` produk terpilih & menghapus produk dengan konfirmasi | `jalan` | Diperbaiki dari `salah arah`/`mati` → ID produk diteruskan & hapus produk persisten. |

### 15. Form Produk & Resep (`/katalog/form` — `product_form_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Validasi nama & harga jual > Rp0, tambah/hapus bahan, estimasi HPP/margin live, `Simpan Produk & Resep`, & `Hapus Produk` (mode edit) | Tambah/ubah/hapus produk lokal melalui `CatalogStockRepository` | `jalan` | Diperbaiki dari `mati` → seluruh operasi CRUD produk & kalkulasi HPP/margin demo berfungsi penuh. |

### 16. Daftar Stok Bahan Baku (`/stok` — `stock_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Filter (`Semua`, `Stok tipis`, `Aman`), `Cek kosong`, & tombol scan restok | Menampilkan jumlah stok lokal yang otomatis bertambah setelah konfirmasi struk belanja | `jalan` | Terhubung ke `CatalogStockRepository`. |

### 17. Laporan Usaha (`/laporan` — `reports_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Tab `Laba Rugi`, `Arus Kas`, `Neraca`, 4 periode, `TrendChartPreview`, `PDF`, `Buka Daftar Transaksi`, navigasi 5 menu | Membaca laporan dinamis dari `ReportRepository` (otomatis terbarui saat transaksi baru dicatat) | `jalan` | Terhubung penuh ke state transaksi & `ReportRepository`. |

### 18. Pratinjau PDF Laporan (`/laporan/pdf` — `report_pdf_preview_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Ringkasan A4 + `DisclaimerBanner` wajib, `Unduh PDF (Contoh)`, & `Kembali ke Laporan` | Menampilkan angka terbaru, ekspor PDF tiruan berjeda via `ReportRepository.exportPdf`, & kembali aman (`canPop()`) | `jalan` | Diperbaiki dari `mati`/`salah arah` → jeda loading + guard `canPop()`. |

### 19. Diagnosis Usaha (`/diagnosis` — `diagnosis_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Skor, `ConfidenceBadge`, `DisclaimerBanner`, 7 indikator buka/tutup, Titik Impas, `Action Plan`, `Growth Plan` | Mengikuti **3 skenario tetap** dari Profil | `jalan` | Terhubung ke `DiagnosisRepository`. |
| `Tanya Konsultasi AI` | Tersembunyi otomatis saat `Izin Analisis AI` dimatikan di Profil | `jalan` | Diperbaiki dari `salah arah` → dikondisikan terhadap `aiConsentEnabled`. |
| `Jadikan langkah` pada `ProblemCard` | Menambah kartu langkah baru ke Action Plan lokal lalu membuka `/action-plan` | `jalan` | Diperbaiki dari `salah arah` → benar-benar menambah item ke Action Plan. |

### 20. Action Plan (`/action-plan` — `action_plan_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Filter status, ketuk kartu (siklus 3 status), & `Tandai selesai` | Animasi perubahan status & **tersimpan lokal** via `DiagnosisRepository` | `jalan` | Diperbaiki dari `mati` → perubahan bertahan saat keluar layar. |

### 21. Growth Plan (`/growth` — `growth_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Status terkunci/terbuka (mengikuti skenario aktif), pilih tujuan, rentang modal, 3 tahap, `Simpan Rencana`, & `DisclaimerBanner` | Menyimpan pilihan tujuan & rentang modal ke penyimpanan lokal via `DiagnosisRepository` | `jalan` | Diperbaiki dari `mati` → tersimpan lokal & memuat ulang pilihan terakhir. |

### 22. Konsultasi AI (`/chat` — `chat_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Guard Izin AI, chip pertanyaan, gelembung chat, `Mengetik...`, tombol aksi, & bersihkan riwayat | Menampilkan layar info saat Izin AI nonaktif; mengirim & menyimpan riwayat chat lewat `AiChatRepository` | `jalan` | Diperbaiki dari `salah arah`/`mati` → izin AI dijaga & riwayat tersimpan lokal. |

### 23. Profil (`/profil` — `profile_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Label **`Mode demo`**, spanduk offline, `Edit Profil Usaha` (`/setup?mode=edit`), kartu `OrganicAmberCard` dinamis | Menampilkan data tersimpan & kembali ke `/profil` setelah edit | `jalan` | Diperbaiki dari `mati`/`salah arah`. |
| **Pemilih 3 Skenario** (`Hari pertama`, `Minggu 3`, `Bulan 3`) & tombol **`Reset data demo`** | Mengganti skenario skor di seluruh aplikasi & mereset semua data lokal dengan konfirmasi | `jalan` | Ditambahkan & terverifikasi persisten. |
| Saklar `Izin Analisis AI`, `Kurangi Animasi`, `Konsultasi AI` (kondisional), `Ekspor Data Usaha`, `Galeri Komponen`, `Keluar dari Akun`, `Hapus Akun` | Seluruh pengaturan tersimpan lokal; izin AI mati menyembunyikan menu AI; logout & hapus akun membersihkan sesi/data lokal dan kembali ke `/login` | `jalan` | Seluruh 100% elemen di Profil berjalan penuh. |

### 24. Galeri Komponen (`/galeri` & `/galeri/transisi` — `gallery_screen.dart`)
| Elemen | Aksi Seharusnya | Status | Catatan Pasca-Perbaikan |
|---|---|---|---|
| Tombol kembali di header + seluruh showcase komponen Task 1 | Kembali ke `/beranda`/`/profil` dengan aman (`canPop()`) | `jalan` | Diperbaiki dari `salah arah` → tombol kembali ditambahkan di `_GalleryHeader`. |
