# Brainstorming Poles Visual — BussnApp ("Buku Kas Emas", Palet Dasar Acuan)

**Tanggal:** 24 Desember 2026  
**Peran:** Senior Product Designer & Flutter Engineer  
**Acuan Utama:** 8 gambar Figma di [docs/reeferensi/](file:///d:/BussnApp/docs/reeferensi) (khususnya `201715.png`, `201423.png`, `201602.png`, `201657.png`, `201637.png`, `201445.png`, `195143.png`, `210759.png`)

---

## (a) Keputusan Warna & Tabel Hex Mengikat

> [!IMPORTANT]
> **Usulan gradasi hijau di `docs/audit_visual.md` §4 DIBATALKAN** berdasarkan keputusan pengguna (24-12-2026). Seluruh aplikasi tetap setia 100% pada **palet warna dasar gambar acuan** (krem kertas kas + emas matahari + amber kartu + tinta gelap). Hijau hanya hadir pada logo daun `#5FC95D` dan lencana status `"Baik"` `#1F7A1D`. Tambahan token hanya berupa turunan terang/gelap dari keluarga warna dasar yang sama untuk tepi bawah *keycap*, sorotan atas, dan pemisah tipis — **tanpa memperkenalkan warna baru**.

### Palet Dasar Acuan (Tetap)
| Peran | Token | Hex | Keterangan |
|---|---|---|---|
| Latar dasar | `bg` | `#FFFDF7` | Kertas krem bersih |
| Latar hangat / kartu utama | `bgWarm` / `surfaceCard` | `#F7F3EA` | Kartu skor, hero, tombol sekunder krem |
| Bilah navigasi & header | `surfaceNav` | `#F1E7D1` | Nav bawah berlekuk & header Beranda |
| Input & kartu opsi | `surfaceInput` | `#F3E8CD` | Input teks, kotak alert login, opsi durasi |
| Emas utama | `primary` | `#F5C242` | Muka tombol primer, cincin skor, kartu kategori |
| Emas ditekan / fokus | `primaryPressed` | `#F0B429` | Border fokus, pangkal busur skor |
| Emas pastel | `primarySoft` | `#FFE093` | Tile pintasan, 4 aspek, CTA Action Plan, coretan sinar |
| Kartu sorotan amber | `amberCard` | `#FFAF2A` | Lapis dasar `OrganicAmberCard` (maks 1 per layar) |
| Kurva organik amber | `amberCardAccent` | `#FFC256` | Lapis kurva organik kanan `OrganicAmberCard` |
| Lingkaran amber lembut | `amberCardLight` | `#FFCA73` | Aksen bulat dalam `OrganicAmberCard` |
| Tinta utama | `textPrimary` / `darkAction` | `#1F2430` | Judul, label tombol primer (kontras 9,37:1 di `#F5C242`), ikon |
| Teks sekunder | `textMuted` | `#565B66` | Subjudul & label (kontras ≥ 6,15:1 di krem) |
| Hijau daun logo | `brandLeafGreen` | `#5FC95D` | Eksklusif untuk logo `BussnApp` |
| Hijau status Baik | `scoreGreen` | `#1F7A1D` | Eksklusif untuk lencana `"Baik"` / skor 80–100 |

### Turunan Tekstur, Tepi *Keycap*, & Gradasi Satu Keluarga (Tambahan Task 6)
| Token / Gradasi | Hex | Fungsi Visual | Kontras Teks di Atasnya |
|---|---|---|---|
| `primaryLip` | `#D9A227` | Tepi bawah solid *keycap* 3D tombol/tile emas | — (bayangan tepi 4 dp) |
| `primaryHighlight` | `#FAD565` | Puncak busur skor & sorotan ringan | `#1F2430` → 10,8:1 |
| `amberLip` | `#E3931C` | Tepi bawah solid *keycap* `OrganicAmberCard` | — (bayangan tepi 4 dp) |
| `creamLip` | `#E2D5B8` | Tepi bawah solid *keycap* tombol sekunder krem & keypad | — (bayangan tepi 4 dp) |
| `pastelLip` | `#EFCB63` | Tepi bawah solid *keycap* tile pastel `#FFE093` | — (bayangan tepi 4 dp) |
| `hairline` | `#ECE3CE` | Garis pemisah tipis `1 px` di dalam `HairlineGroup` | — (divider halus) |
| `glowWarm` | `#FFE9B0` | Pendar radial lembut di pojok kanvas layar | — (transparan bertahap) |
| `BussnGradients.goldFace` | `#F9CF5C` → `#F5C242` | Muka tombol & tile utama (atas ke bawah) | `#1F2430` → 9,37–10,4:1 |
| `BussnGradients.pageWarm` | `#FFFDF7` → `#F9F2E2` | Latar kanvas kertas hangat | `#1F2430` → 14,5:1+ |
| `BussnGradients.aiGlow` | `#FFFDF7` → `#FFE7A6` | Latar vertikal lembut Konsultasi AI (`201445.png`) | `#1F2430` → 12,1:1+ |
| `BussnGradients.amberFace` | `#FFB83D` → `#FFAF2A` | Muka kartu sorotan `OrganicAmberCard` (`201715.png`) | `#1F2430` → 8,2:1+ |

---

## (b) Daftar "Tanda Vibes Coding" & Obat Konkretnya

| No | Gejala "Vibes Coding Design" (dari `audit_visual.md` §3) | Obat Desain di Tahap B |
|---|---|---|
| 1 | **Ikon Material polos dalam lingkaran warna datar** di Onboarding, Profil, Chat AI, Pintasan, dan Empty State | Ganti dengan **24 aset ilustrasi kustom** (20 aset 3D clay ala `201602`/`201715`/`201657` + 4 aset flat tinta ala `201637`/`201423`) via `BussnIllustration` lengkap dengan *contact shadow* elips lembut. |
| 2 | **Blob latar generik berulang** (4 kapsul `+` miring + setengah lingkaran krem kiri di hampir semua layar) | Hapus setengah lingkaran kiri; ganti dengan **coretan sinar diagonal + pendar radial `glowWarm`** dengan 5 varian posisi (`topRight`, `topLeft`, `bottomRight`, `split`, `none`) yang dibedakan antar layar (`201423`, `201657`). |
| 3 | **Tombol kuning datar tanpa bobot fisik** | Ubah menjadi **tombol/tile *keycap* 3D**: muka gradasi satu keluarga (`goldFace`/`#F7F3EA`), sorotan tepi atas putih 35%, tepi bawah solid (`primaryLip`/`creamLip`), dan animasi fisik turun `3 px` + tepi menipis saat ditekan (`201602`, `201657`). |
| 4 | **"Sup kartu seragam"** (`#F7F3EA` + border tipis untuk semua baris) | Pecah keseragaman memakai **`HairlineGroup`** (1 permukaan putih/krem berbayangan `soft` dengan pemisah `1 px` `hairline`) untuk buku besar Transaksi, rincian Laporan, 7 Indikator, baris CSV, dan pengaturan Profil. |
| 5 | **Inflasi `OrganicAmberCard`** (3–5 kartu oranye bertumpuk di Stok & Action Plan) | Batasi disiplin **maksimal 1 `OrganicAmberCard` per layar** (Profil usaha, Masalah #1 Diagnosis, Tugas belum selesai pertama Action Plan, Ringkasan Stok tipis). Sisanya memakai kartu krem *keycap* atau baris `HairlineGroup`. |
| 6 | **Chip QA / simulasi "bocor" mencuri bagian atas layar** (`Normal \| Galat \| Terkunci`, `Isi \| Hari ke-1 \| Memuat`, `Isi \| Memuat \| Kosong`) | Kemas ulang ke **`DemoModeBar`** — kontrol segmented ramping satu baris (tanpa scroll baru) dengan teks identik agar tetap bersih, hemat tempat, dan 100% kompatibel dengan seluruh test Task 5. |
| 7 | **Cacat visual yang merusak rasa produk jadi** (teks `"Sedang: Sedang:"`, nominal Transaksi turun baris rata kiri, kotak ganda 7 Indikator, shutter ganda Scan Struk, tombol Stok ganda, handle `@warungkopisenja`, 4 preset vertikal Penjualan Cepat) | Perbaiki seluruhnya satu per satu di komponen & layar terkait tanpa mengubah alur atau logika Task 5. |

---

## (c) 7 Elemen Khas ("Rasa Desainer" dari Acuan)

1. **Tombol & Tile *Keycap* 3D:** Muka gradasi tipis + tepi bawah solid lebih gelap `4 dp` (`primaryLip`, `creamLip`, `pastelLip`, `amberLip`) + sorotan tepi atas putih transparan. Saat ditekan, fisik turun `3 px` dan tepi bawah menipis ke `1 dp` (`201602`, `201657`).
2. **Sunburst Emas Aktif (`SunburstGlow`):** 8 sinar membulat `#F5C242` & `#FFE093` di belakang ikon tab aktif pada bilah navigasi bawah krem `#F1E7D1` yang memiliki tonjolan organik tengah (`201657`, `201715`, `201423`).
3. **Coretan Sinar Diagonal Variatif (`BussnWarmCanvas`):** 5–7 coretan sinar `RRect` menyebar dari sudut luar layar + pendar `glowWarm` yang penempatannya bervariasi per layar (`201423`, `201657`).
4. **Ilustrasi Dua Gaya Terpadu (`BussnIllustration`):** 20 ilustrasi **3D clay hangat** (toko, koin, kalender, buku kas, notepad+pena, robot, avatar, dll.) + 4 ilustrasi **flat vektor bertinta tebal `#1F2430`** khusus grid 4 aspek kesiapan (`201637`, `201423`).
5. **`OrganicAmberCard` + `OrganicAmberRow` Berwibawa:** Muka `amberFace`, kurva organik kanan `#FFC256` dari atas ke bawah, lingkaran `#FFCA73` + 2 titik putih transparan, tepi *keycap* `amberLip`, dan baris bersekat garis putih 35% (`201715`) — dibatasi maksimal 1 per layar.
6. **Kartu Krem Lebar Berbayangan `soft` & Meteran Skor Menumpuk:** Kartu krem tanpa border kaku dengan bayangan lembut menyebar `(0, 10)` blur 24, dipadu cincin skor emas tebal `14 dp` berujung bulat + titik ujung bercahaya + pil tier yang menumpuk di bawah cincin (`201423`).
7. **Tipografi Tegas & Angka Tabular:** Judul `h2_24` & `h3_20` dengan berat `w800` dan `letterSpacing` rapat (`-0.5` / `-0.3`), angka besar `h1_32` & `display48` (`-1.0`) selalu memakai `FontFeature.tabularFigures()`.

---

## (d) Sistem Efek Permukaan & Pencahayaan

- **Bayangan Berlapis (*Dual-Layer Keycap Shadow*):** `BussnShadows.keycap(lip, pressed)` menggabungkan lapisan tepi solid `(0, pressed ? 1 : 4)` blur `0` dengan bayangan ambient tinta `10%` blur `14` offset `(0, pressed ? 3 : 8)`.
- **Bayangan Lembut Kartu Utama (*Soft Floating Shadow*):** `BussnShadows.soft` = tinta `6%`, blur `24`, offset `(0, 10)` — memberikan elevasi modern tanpa garis tepi kaku.
- **Sorotan Atas (*Top Rim Highlight*):** Garis tepi atas tipis putih `35%` (tombol emas) dan `18%` (`OrganicAmberCard`) untuk meniru pantulan cahaya studio hangat dari arah atas-kiri.
- **Gradasi Satu Keluarga:** Semua gradasi hanya bergeser luminositas/saturasi dalam keluarga krem-emas-amber yang sama (`goldFace`, `pageWarm`, `aiGlow`, `amberFace`) — nol gradasi lintas warna asing, nol ungu-biru, nol *glassmorphism*.

---

## (e) Tabel Konsep Gerak (*Tactile Gold Motion*)

| Peristiwa | Efek Visual & Fisik | Durasi | Kurva | Saat "Kurangi Animasi" Aktif |
|---|---|---|---|---|
| **Tekan tombol / tile *keycap*** | Turun `3 px` (`BussnButton`) / `2 px` (`BussnPressable`), tepi *keycap* menipis `4 → 1 dp`, skala `0,98` / `0,97`, haptik ringan | `100 ms` | `Curves.easeOut` | Perubahan warna instan tanpa geser/skala |
| **Pindah halaman (`buildPage`)** | `FadeTransition` + geser vertikal halus `slideY 0,02 → 0` + skala `0,985 → 1,0` | `250 ms` | `Curves.easeOutCubic` | Langsung tampil di layar tujuan (`0 ms`) |
| **Transisi `Hero` lintas layar** | `Hero(tag: 'receipt-preview')` (Scan → Konfirmasi), `Hero(tag: 'product-<id>')` (Katalog → Form Produk) — unik di level layar | Default Flutter (`~300 ms`) | Standar material arc | Ikut sistem / tidak mengganggu transisi instan |
| **Header menyusut saat digulir** | Beranda (`SliverPersistentHeader` / offset) & Diagnosis (`ScrollController` + `AnimatedBuilder`) menyusutkan judul besar ke bar ringkas | Mengikuti scroll (`1:1`) | Linier mengikuti offset | Tetap mengikuti scroll tanpa efek tambahan |
| **Aktivasi tab bawah (`SunburstGlow`)** | 8 sinar sunburst membesar `0,6 → 1,0` + putar `15°` **satu kali** | `320 ms` | `Curves.easeOutBack` | Langsung tampil penuh tanpa rotasi/skala |
| **Meteran skor (`ScoreGauge`)** | Busur sweep gradient menyapu `0 → target` + angka tabular naik + denyut halus 1 kali saat tiba | `650 ms` | `Curves.easeOutCubic` | Langsung ke angka & sudut akhir |
| **Grafik tren (`TrendChartPreview`)** | Garis kurva tergambar kiri → kanan + area emas muncul + titik terakhir menonjol | `550 ms` | `Curves.easeOutCubic` | Langsung tergambar penuh |
| **Perayaan berhasil (`CelebrationBurst`)** | 10 partikel coretan emas & titik krem memancar + lingkaran centang mekar **satu kali** (simpan struk/transaksi, selesaikan Action Plan) | `700 ms` | `Curves.easeOutCubic` | Langsung menampilkan centang statis |
| **Ganti slide onboarding / pilih kategori** | Ilustrasi masuk `fade + scale 0,94→1 + slideY` (1 kali); tile kategori terpilih memantul `1,03` (1 kali) | `280 ms` / `200 ms` | `Curves.easeOutBack` | Langsung ke keadaan akhir |
| **Tab laporan & panel indikator** | Indikator emas geser (`AnimatedAlign`) & panel rincian buka-tutup (`AnimatedSize`) | `220 ms` | `Curves.easeOutCubic` | Berpindah instan (`Duration.zero`) |

---

## (f) Rencana Penyempurnaan Per Layar (Langkah 4–9)

1. **Beranda (`home_screen.dart`, tetap `CustomScrollView`):** Header bertakik ala `201637.png` (logo, `"Halo Said!"` `w800`, avatar 3D `avatar_said` 64 dp berbingkai emas 3 px) yang menyusut ke bar ringkas (`Visibility` agar teks `"Halo Said!"` tetap unik 1 widget); `DemoModeBar` (`Isi | Hari ke-1 | Memuat`) + tautan kecil `'Galeri'` dalam 1 baris; kartu hero skor krem lebar berbayangan `soft` + `ConfidenceBadge` tanpa duplikat `"Sedang: Sedang:"`; strip metrik 3 kolom bersekat vertikal; 4 pintasan cepat tile pastel `#FFE093` *keycap* + art 3D yang muat *above the fold*; grid 4 aspek dengan 4 art Gaya B; CTA Action Plan ala `201423.png`; Hari ke-1 memakai art `notepad_pen` + checklist `HairlineGroup`; skeleton Memuat mengikuti tata letak baru.
2. **Splash, Onboarding, Login/Daftar, Setup:** Splash (`split` rays + sunburst 1 kali belakang logo); Onboarding 3 layar (art 200 dp `ledger_book`, `receipt`, `chart_up` + contact shadow + progress pil melebar ala `201602`); Login/Daftar (kelopak bunga 4-daun emas halus di kanan atas ala `195143`, `DemoModeBar` mengganti chip `Normal | Galat | Terkunci`, alert terkunci dengan art `padlock`); Setup langkah 1 meniru komposisi **"semanggi" `201602.png`** (hero `store` + 4 tile *keycap* emas 2×2 ber-radio dot + lingkaran tengah `"Lainnya"` dengan `coin` via `Stack`), langkah 2–5 kartu opsi krem *keycap* + art (`calendar`, `store`, `coin`, `boxes`).
3. **Alur Catat & Struk:** Scan Struk (viewfinder tinta ber-bracket sudut emas, mock struk 70% lebar miring `-2°` dengan `Hero(tag: 'receipt-preview')`, garis pindai emas berpendar, **hapus shutter bulat ganda**, sisakan tombol keycap `'Ambil Foto & Pindai Struk'`); Konfirmasi Struk (`Hero(tag: 'receipt-preview')` pada `ReceiptCard`, hapus chip atas `'Uji struk dobel'`, sisakan `'Coba dialog struk dobel'`, simpan → `CelebrationBurst`); Penjualan Cepat (jendela nominal 48 sp `w800`, 4 preset jadi grid 2×2 ringkas, keypad keycap krem); Pengeluaran (10 kategori grid 5×2 tile pastel, terpilih keycap emas + pantul); Rekap Harian (strip Masuk/Keluar/Selisih + form `HairlineGroup`); Impor CSV (baris pratinjau dalam `HairlineGroup`).
4. **Diagnosis, Action Plan, Growth:** Diagnosis (tetap `ListView`, header menyusut via `ScrollController` + `AnimatedBuilder`, kartu skor ala `201423`, grid 4 aspek 2×2 art Gaya B + persen 20 sp `w800` + pil `Baik`/`Cukup`, 7 indikator dalam 1 `HairlineGroup` tanpa kotak ganda, strip titik impas, hanya `ProblemCard` #1 yang amber); Action Plan (kartu progres animatif, tugas belum selesai #1 `emphasis: true`, sisanya kartu krem keycap, `"Tandai selesai"` → `CelebrationBurst` + transisi ke gaya selesai); Growth (terkunci dengan art `padlock` + syarat `HairlineGroup`, tile tujuan dengan art `target`/`chart_up`, bar rentang modal min–maks, 3 tahap stepper vertikal ber-simpul emas + garis putus-putus).
5. **Laporan & PDF:** Segmented control geser (`Laba Rugi | Arus Kas | Neraca`), periode pil ringkas 1 baris `Wrap`, `DemoModeBar` (`Isi | Memuat | Kosong`) — hemat ≥50% ruang atas; hero angka utama 32 sp `w800` + art `coin`/`chart_up` + pil delta; grafik tren animasi kiri-kanan; baris laporan dalam `HairlineGroup` (subtotal tebal, angka kanan tabular); PDF dengan kop garis emas + logo & skala masuk `0,96→1`.
6. **Transaksi, Katalog, Stok, Form Produk, Chat AI, Profil, Galeri:** Transaksi (perbaiki nominal ke `Row(Expanded, nominal kanan)` dalam `HairlineGroup` per tanggal, latar geser-hapus merah lembut); Katalog (hapus aksi `'Stok'` ganda di AppBar, tile monogram + pil margin, `Hero(tag: 'product-$id')` ke Form Produk); Stok (1 `OrganicAmberCard` ringkasan stok tipis + daftar baris `HairlineGroup` dengan bar level); Form Produk (header monogram `Hero` + pratinjau margin); Chat AI (latar `aiGlow`, maskot `robot` 96 dp di lingkaran emas, gelembung berekor halus); Profil (tetap `ListView` meniru `201715`: avatar bulat 112 dp `avatar_said` cincin tinta 3 px, handle konsisten `@kedaiminumansaid`, tombol Edit keycap emas, pembatas tinta 1 px, 1 `OrganicAmberCard` 4 baris dengan art 3D, pengaturan dalam `HairlineGroup`); Galeri (tampilkan komponen baru tanpa mengubah kontrol yang diuji).

---

## (g) Daftar 24 Aset Ilustrasi & Prompt

Semua aset dihasilkan mentah ke `scratch/art_raw/<nama>.png`, dibersihkan latarnya via flood-fill + Gaussian feather + crop 6% + resize LANCZOS (`640 px` untuk hero: `store`, `notepad_pen`, `robot`, `avatar_said`, `chart_up`, `receipt`; `384 px` untuk lainnya), dan disimpan ke `frontend/assets/illustrations/<nama>.png`.

- **Gaya A — 3D Clay (20 aset, acuan `201602`, `201715`, `201657`):**  
  Prompt dasar: *"3D clay render icon, soft glossy clay material, chunky rounded shapes, warm studio light from top-left, slight 3/4 isometric view, palette limited to golden yellow #F5C242, amber #FFAF2A, cream #F7F3EA, white, warm red #E8553D accents, charcoal #1F2430 details, single object centered with generous margin, isolated on pure flat white #FFFFFF background, no ground shadow, no text, no letters, no watermark, square 1:1."*  
  Objek: `store`, `shopping_bag`, `briefcase`, `home_store`, `coin`, `calendar`, `ledger_book`, `notepad_pen`, `receipt`, `cash_register`, `wallet`, `spreadsheet`, `boxes`, `chart_up`, `target`, `clipboard_check`, `padlock`, `robot`, `avatar_said`, `document_pdf`.
- **Gaya B — Flat Vektor Bertinta (4 aset, acuan `201637`, `201423`):**  
  Prompt dasar: *"flat vector spot illustration, bold charcoal #1F2430 outlines, flat fills golden yellow #F5C242, pale yellow #FFE093 and white, small sparkle tick marks, minimal, centered, isolated on pure white #FFFFFF, no text, 1:1."*  
  Objek: `aspect_keuangan`, `aspect_administrasi`, `aspect_pemisahan`, `aspect_pertumbuhan`.

---

## (h) Pagar Keamanan Wajib (Kompatibilitas Test Task 5 & Aturan Proyek)

1. **Verifikasi Grep Sebelum Ubah Teks:** Seluruh teks & ikon yang dicari `test/widget_test.dart` dan `integration_test/app_test.dart` (`'Galat'`, `'Terkunci'`, `'Hari ke-1'`, `'Memuat'`, `'Kosong'`, `'Isi'`, `'Coba dialog struk dobel'`, `'Ambil Foto & Pindai Struk'`, `'Catat Rp25.000'`, `'Tandai selesai'`, `'Halo Said!'`, `'Galeri Komponen'`, `'Cek kosong'`, `'Cek offline'`, `'Hapus Akun'`, `'Keluar dari Akun'`, `'Skenario Skor Demo'`, `'Izin Analisis AI'`, `Icons.add_rounded`, dll.) wajib tetap tampil dan dapat diketuk di alur yang sama.
2. **Jangan Ganti Root Scroll / Jangan Tambah `Scrollable` Baru:** Pertahankan `CustomScrollView` (Beranda, Galeri), `ListView` (Diagnosis, Action Plan, Growth, Profil), dan `SingleChildScrollView` (Login, Daftar, Setup, Konfirmasi Struk, Penjualan Cepat). Baris chip/mode memakai `Row`+`Flexible` atau `Wrap`.
3. **Keunikan Teks `'72%'` & `'Halo Said!'` di Beranda:** Teks `'72%'` hanya boleh muncul sekali di pohon widget Beranda (`findsNothing` lalu `findsOneWidget`); header menyusut memakai `Visibility` (bukan `Opacity(0)`) agar tidak menduplikasi widget teks.
4. **Tag `Hero` di Level Layar:** Tidak menaruh `Hero` di dalam widget bersama (`ScoreGauge`, `ReceiptCard`, dll.) agar `/galeri` tidak mengalami konflik tag duplikat.
5. **Integritas Logika & Aturan Kode:** Repository, provider, router, dan alur Task 5 tidak diubah (kecuali perbaikan bug tampilan handle profil); wajib `package:material_ui/material_ui.dart` (dilarang `package:flutter/material.dart`); patuh `BussnMotion.isReduced`; dilarang emoji, gradien ungu-biru, glassmorphism, blob acak, dan kata terlarang; disclaimer wajib utuh di Skor, Growth, dan PDF.
