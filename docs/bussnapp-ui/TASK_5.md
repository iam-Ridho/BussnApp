# Task 5: Sambungkan semua layar (versi beta/demo)

Baca: 01_ATURAN_DESAIN.md, TASK_1.md sampai TASK_4.md, dan kode di lib/.
Task ini menggantikan larangan "tanpa logika" di task sebelumnya. Tetap tanpa server, kunci API, atau AI asli. Tampilan jangan diubah kecuali untuk memperbaiki yang rusak.

## Tahap A: Audit
Klik dan telusuri semua layar. Tulis docs/audit_tombol.md: layar, elemen, aksi seharusnya, status (jalan, mati, salah arah). Tunjukkan ke saya, lalu lanjut.

## Tahap B: Kerangka logika
1. Riverpod untuk state, go_router untuk semua rute, tombol kembali benar.
2. `lib/domain/repositories/` berisi antarmuka per fitur. Layar hanya memanggil antarmuka ini.
3. `lib/data/demo/` berisi implementasi demo. Tim backend cukup menggantinya.
4. Data tersimpan lokal (shared_preferences, JSON) agar tidak hilang saat aplikasi ditutup. Sediakan tombol "Reset data demo" di Profil.
5. Hitungan sederhana (omzet, pengeluaran, kas, stok) hanya di `lib/data/demo/`, diberi komentar `DEMO: diganti server`.
6. Skor, indikator, dan masalah memakai 3 skenario tetap: hari pertama, minggu 3, bulan 3. Ada pemilih skenario di Profil. Jangan membuat rumus skor sendiri.
7. OCR, chat AI, dan PDF bank tiruan: hasil contoh dengan jeda singkat.

## Tahap C: Alur yang harus beroperasi
- Daftar, login, setup, Beranda, logout
- Catat penjualan/pengeluaran, muncul di transaksi, Beranda, dan laporan
- Scan struk tiruan, koreksi, simpan, stok bertambah
- Tambah, ubah, hapus produk dan transaksi
- Masalah, jadikan langkah, ubah status di Action Plan
- Ganti periode laporan, Growth, chat, izin AI mati menyembunyikan fitur AI
- Validasi form dengan pesan jelas

## Kriteria selesai
- [x] Tidak ada tombol mati di docs/audit_tombol.md
- [x] Integration test lolos: login, scan struk, catat penjualan, lihat laporan, ubah status langkah
- [x] flutter analyze dan flutter test tanpa error
- [x] Ada label "Mode demo" di Profil
- [x] docs/serah_terima_backend.md: daftar antarmuka, data yang dibutuhkan, dan bagian tiruan

Laporkan yang belum jalan dengan jujur. Jangan lanjut ke Task 6.
