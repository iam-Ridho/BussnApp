# Task 6: Pikirkan ulang dan poles tampilan

Peranmu: desainer produk senior sekaligus Flutter engineer. Aplikasi sudah berfungsi; buat ia berkarakter, tidak generik, tidak membosankan.
Baca: 01_ATURAN_DESAIN.md, docs/analisis_desain.md, dan semua gambar di docs/.

## Tahap A: Kritik (belum boleh mengubah kode)
1. Ambil screenshot tiap layar. Jika tidak bisa, minta saya mengirimnya.
2. Tulis docs/audit_visual.md: nilai 1-10 per layar untuk hierarki, penempatan, warna, huruf, gerak. Sebutkan yang terasa generik atau AI slop dan alasannya.
3. Usulkan satu arah penyempurnaan yang tetap setia pada gambar acuan: elemen khas, palet gradasi (hex), gaya ilustrasi, dan konsep gerak.
Berhenti dan tunggu persetujuan saya.

## Tahap B: Poles
Urutan: token dan komponen, lalu Beranda, onboarding, Catat, Diagnosis, Laporan, sisanya.
- Gradasi dari keluarga hijau brand dengan aksen hangat, hanya di area penting (header skor, tombol utama, onboarding). Teks di atasnya tetap terbaca.
- Penempatan: satu fokus per layar, skala huruf tegas, ruang napas, variasikan susunan; jangan semua berupa kartu seragam.
- Gerak: transisi hero antar layar, header menyusut saat digulir, meteran skor dan grafik hidup, respons sentuh, perayaan singkat saat berhasil.
- Keadaan kosong dan memuat ikut dirancang.

## Larangan
Gradien ungu-biru, blob acak, efek kaca di semua tempat, ikon emoji, animasi berulang tanpa fungsi. Jangan mengubah alur atau logika Task 5.

## Kriteria selesai
- [x] Screenshot sebelum dan sesudah disimpan di docs/
- [x] Kontras teks minimal 4,5:1, skala teks 130% aman
- [x] Kurangi animasi tetap berfungsi
- [ ] Lancar di `flutter run --profile` pada HP asli (target 60 fps)
- [x] Semua test Task 5 tetap lolos
