# Aturan desain dan gerak

## Lingkup
Flutter, tampilan saja. Tanpa backend, database, jaringan, atau logika bisnis. Semua angka ditulis tetap di `lib/data/dummy.dart`. Tombol hanya berpindah layar atau mengganti keadaan tampilan.
Paket: go_router, flutter_animate, fl_chart. Font Plus Jakarta Sans di assets.
Struktur: `lib/theme/`, `lib/widgets/`, `lib/screens/`, `lib/data/`.

## Arah visual
Hangat, ramah UMKM, dan transparan dengan palet krem hangat dan aksen emas-amber (mengacu pada seluruh gambar referensi di `docs/reeferensi/` dan dirinci di `docs/analisis_desain.md`). Elemen khas: meteran skor cincin melingkar penuh (`ScoreGauge` 360°), kartu sorotan amber bermotif kurva organik (untuk masalah, action plan, ringkasan usaha), dan kartu bertepi sobekan struk (`ReceiptCard`, hanya untuk struk dan ringkasan transaksi). Selebihnya tenang, lapang, dan menggunakan hierarki elevasi (tidak semua kartu berbayang seragam).

## Token
*(Diperbarui mengikuti gambar acuan di `docs/reeferensi/` sambil menjaga kontras WCAG ≥ 4,5:1.)*
- Latar & permukaan: bg `#FFFDF7`, bg hangat / kartu utama `#F7F3EA`, surface `#FFFFFF`, surface nav/header `#F1E7D1`, isian input `#F3E8CD`, garis `#E4D8BE`.
- Warna merek & aksen: primer emas `#F5C242`, primer tekan/border fokus `#F0B429`, emas pastel `#FFE093`, kartu amber `#FFAF2A` (motif `#FFC256` & `#FFCA73`), hijau daun logo `#5FC95D`, tombol gelap `#1F2430`.
- Teks: teks utama `#1F2430` (termasuk di atas tombol primer `#F5C242` agar kontras 9,37:1 ≥ 4,5:1), teks redup `#565B66` (≥ 5,5:1 di semua latar), tautan emas tua `#9A5B00`, teks di atas gelap/hijau `#FFFFFF`.
- Semantik skor & OCR: merah `#D64545` (isi `#FEE2E2`, teks `#B91C1C`), oranye `#EE8A2B` (isi `#FFEDD5`, teks `#C2410C`), kuning `#F5C242` (isi `#FEF3C7`, teks `#92400E`), hijau skor `#1F7A1D` (isi `#DCFCE7`, teks `#166534`), isian ragu OCR `#FFF3C4` (border `#F0B429`, teks `#92400E`), nonaktif `#E6E0D3`.
- Skor: 0-39 merah (Belum Siap), 40-59 oranye (Perlu Perbaikan), 60-79 kuning (Cukup Siap), 80-100 hijau (Siap Berkembang), selalu disertai label teks dan ikon.
- Huruf: Plus Jakarta Sans 12/14/16/20/24/32/48, angka tabular. Spasi kelipatan 4. Radius: input/tombol/kartu aksi 12, kartu thumbnail 14, kartu utama/hero 20, sheet 24.

## Gerak (buat di lib/theme/motion.dart)
| Momen | Gerak | Durasi |
|---|---|---|
| Tombol ditekan | skala 0,97 + haptik ringan | 100 ms |
| Pindah layar | geser dan pudar | 250 ms |
| Kartu masuk pertama kali | berurutan, jeda 40 ms, maks 6 | 250 ms |
| Sheet Catat | naik dengan pegas halus | 300 ms |
| Meteran skor | busur terisi, angka menghitung naik | 600 ms |
| Grafik | tumbuh dari sumbu | 500 ms |
| Berhasil simpan | centang tergambar, struk meluncur | 600 ms |
Gerak hanya untuk menjawab sentuhan atau menunjukkan perubahan, tanpa animasi berulang kecuali memuat. Jika `MediaQuery.disableAnimations` aktif, langsung ke keadaan akhir. Target 60 fps.

## Wajib
Area sentuh 48 dp, kontras 4,5:1, teks tetap rapi di skala 130%. Tiap layar punya keadaan isi, kosong, memuat (skeleton), dan galat jika relevan.
Layar skor, Growth, dan PDF memuat: "Skor ini pemandu kesiapan usaha, bukan penilaian kelayakan kredit."
Dilarang menulis "layak kredit", "pasti disetujui", "jaminan pinjaman".
Teks bahasa Indonesia sehari-hari, sapa "kamu".
Hindari gradien ungu-biru, ikon emoji, dan kartu seragam berbayang di semua tempat.
