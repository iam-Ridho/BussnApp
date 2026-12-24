# Analisis Desain Visual BussnApp

Dokumen ini menjadi acuan utama implementasi tampilan (UI) Flutter BussnApp berdasarkan seluruh gambar referensi di folder `docs/reeferensi/`. Jika terdapat perbedaan tampilan antara gambar acuan dan `docs/bussnapp-ui/01_ATURAN_DESAIN.md`, **tampilan mengikuti gambar acuan**, sedangkan aturan aksesibilitas (area sentuh ≥ 48 dp, kontras ≥ 4,5:1, skala teks 130%), disclaimer wajib, dan larangan kata tetap berlaku penuh.

---

## 1. Daftar File Gambar Sumber

Seluruh 8 file gambar yang tersedia di `docs/reeferensi/` telah dibuka dan dianalisis satu per satu:

| No | Nama File Sumber | Resolusi | Layar yang Ditampilkan |
|---|---|---|---|
| 1 | `docs/reeferensi/Screenshot 2026-12-23 195143.png` | 745×524 | Login 3 keadaan: Normal (`iPhone 13 & 14 - 7`), Galat (`- 8`), Akun Terkunci Sementara (`- 9`) |
| 2 | `docs/reeferensi/Screenshot 2026-12-23 201423.png` | 220×478 | Hasil Readiness Check (`Hasil Readiness Check 14`) — skor 72%, 4 ringkasan aspek, CTA Action Plan, navigasi bawah |
| 3 | `docs/reeferensi/Screenshot 2026-12-23 201445.png` | 224×451 | Konsultasi AI (`AI Consultant`) — maskot robot, CTA analisis, 3 chip pertanyaan cepat, input pesan |
| 4 | `docs/reeferensi/Screenshot 2026-12-23 201602.png` | 285×576 | Onboarding 1 (`Kenali bisnis kamu` / `Jenis Usaha Kamu Apa?`) — progress 5 langkah, selektor kategori 5 bentuk |
| 5 | `docs/reeferensi/Screenshot 2026-12-23 201637.png` | 288×579 | Beranda (`Halo Said!`) — header berlekuk + avatar, kartu hero CTA, grid 4 aspek, navigasi bawah |
| 6 | `docs/reeferensi/Screenshot 2026-12-23 201657.png` | 296×570 | Intro Readiness Check (`Siap untuk mengetahui seberapa siap bisnismu?`) — progress 12 langkah, 2 tombol CTA |
| 7 | `docs/reeferensi/Screenshot 2026-12-23 201715.png` | 287×579 | Profil (`Angga Esteh`) — foto profil bulat, tombol Edit, kartu ringkasan usaha amber bermotif organik |
| 8 | `docs/reeferensi/Screenshot 2026-12-23 210759.png` | 749×497 | Papan alur Figma 14 layar: `AI Consultant` (1–10), `AI Insight` (4), `Detail Analisis` (5), `AI Rekomendasi`, `Action plan`, `Onboarding 1`, `Onboarding 2` (`Sudah Berapa Lama Berjalan?`) |

---

## 2. Sistem Warna (Hex Terukur dari Gambar)

Nilai warna diukur langsung dari piksel gambar acuan, dengan penyesuaian kontras WCAG 4,5:1 pada warna teks tertentu (tercatat jelas di kolom catatan).

### 2.1 Warna Permukaan & Latar
| Token | Hex | Sumber Gambar | Penggunaan |
|---|---|---|---|
| `bg` | `#FFFDF7` | `201602`, `201637`, `201657` | Latar halaman dasar putih-krem hangat |
| `bgWarm` | `#F7F3EA` | `195143`, `201423`, `201637`, `201715` | Permukaan halaman form/profil, latar kartu utama & tombol sekunder |
| `bgGradientTop` | `#FFE093` | `201637`, `201445` | Aksen gradien emas-pastel di header hero & layar AI |
| `bgGradientMid` | `#F7EDD6` | `201445`, `201715` | Transisi gradien krem hangat |
| `surface` | `#FFFFFF` | `195143`, `201602`, `201657` | Permukaan bersih (pil putih, radio dot, progress tidak aktif, kartu struk) |
| `surfaceCard` | `#F7F3EA` | `201423`, `201637`, `201445` | Kartu utama (Hero, Kartu Skor, Wadah 4 Aspek, Chip saran AI) |
| `surfaceNav` | `#F1E7D1` | `201637`, `201423`, `201715` | Header Beranda dan bilah navigasi bawah |
| `surfaceInput` | `#F3E8CD` | `195143`, `210759` (Onboarding 2) | Isian kolom input teks, kartu opsi durasi usaha, kotak alert login |
| `surfaceSubtle` | `#EFE4C9` | `201445`, `210759` | Kolom input chat & track progress bar (`#E6DEC8`) |
| `border` | `#E4D8BE` | `195143`, `201445` | Garis tepi kartu/input normal dan garis pemisah tipis |

### 2.2 Warna Merek & Aksen Utama
| Token | Hex | Sumber Gambar | Penggunaan |
|---|---|---|---|
| `primary` | `#F5C242` | `201602`, `201637`, `201657`, `201423`, `201445`, `201715` | Tombol utama, busur skor Cukup Siap, pil progres aktif, kartu kategori, gelembung user |
| `primaryPressed` | `#F0B429` | `195143`, `201445` | Keadaan tombol ditekan, border fokus input (`#F1BC41`), lingkaran maskot AI (`#F4B51A`) |
| `primarySoft` | `#FFE093` | `201637`, `201423` | Thumbnail 4 aspek, kartu CTA Action Plan, pancaran glow tab aktif navigasi |
| `amberCard` | `#FFAF2A` | `201715`, `210759` (AI 5, Rekomendasi, Action Plan) | Kartu sorotan (Profil usaha, ProblemCard, ActionCard, Rekomendasi) |
| `amberCardAccent` | `#FFC256` | `201715`, `210759` | Motif kurva organik lapis kedua di dalam kartu amber |
| `amberCardLight` | `#FFCA73` | `201715`, `210759` | Motif lingkaran dekoratif di dalam kartu amber |
| `brandLeafGreen` | `#5FC95D` | `195143`, `201637` | Aksen daun hijau khusus pada logo `BussnApp` |
| `darkAction` | `#1F2430` | `210759` (Onboarding 2: tombol `Kembali`) | Tombol aksi gelap sekunder / teks utama |

### 2.3 Warna Teks (Terverifikasi Kontras WCAG ≥ 4,5:1)
| Token | Hex | Rasio Kontras | Catatan Sumber & Aksesibilitas |
|---|---|---|---|
| `textPrimary` | `#1F2430` | 15,5:1 (`#FFFFFF`), 14,0:1 (`#F7F3EA`), 9,4:1 (`#F5C242`) | Terukur langsung dari semua judul & ikon di `195143`, `201637`, `201602`. Dipakai juga untuk label tombol primer `#F5C242` (mengikuti `201637`, `201657`, `201445`; di `195143`/`201602`/`201715` tombol memakai teks putih namun kontras hanya 1,66:1 sehingga distandarkan ke `#1F2430`). |
| `textMuted` | `#565B66` | 6,8:1 (`#FFFFFF`), 6,15:1 (`#F7F3EA`), 5,59:1 (`#F3E8CD`) | Di gambar acuan memakai `#8F9197` (rasio hanya 2,85:1). Digelapkan sedikit ke nuansa slate dingin yang sama agar lolos WCAG 4,5:1 di seluruh permukaan. |
| `textAccentLink` | `#9A5B00` | 4,90:1 (`#F7F3EA`), 5,45:1 (`#FFFFFF`) | Tautan teks bernuansa emas (mis. `Daftar` di `195143`); warna emas terang `#F0B429` sebagai teks di atas krem gagal kontras sehingga digelapkan ke amber tua. |
| `textOnDark` | `#FFFFFF` | 15,5:1 (`#1F2430`), 5,44:1 (`#1F7A1D`) | Teks di atas tombol gelap `#1F2430` dan lencana hijau `#1F7A1D`. |

### 2.4 Warna Semantik Skor, Status, & Penanda OCR
| Token | Hex Utama | Latar Lembut | Teks Kontras (≥4,5:1) | Sumber & Penggunaan |
|---|---|---|---|---|
| `scoreRed` (0–39: Belum Siap) | `#D64545` | `#FEE2E2` | `#B91C1C` (5,30:1) | Dari `01_ATURAN_DESAIN.md` + aksen merah `210759` (AI Insight 4) |
| `scoreOrange` (40–59: Perlu Perbaikan) | `#EE8A2B` | `#FFEDD5` | `#C2410C` (4,52:1) | Dari `01_ATURAN_DESAIN.md` & selaras dengan `amberCard` |
| `scoreYellow` (60–79: Cukup Siap) | `#F5C242` | `#FEF3C7` | `#92400E` (6,37:1) | Terukur langsung dari busur 72% `201423` & `210759` |
| `scoreGreen` (80–100: Siap Berkembang / Baik) | `#1F7A1D` | `#DCFCE7` | `#166534` (6,49:1) | Disesuaikan dari pil `Baik` `#1F941D` di `201423` (3,95:1 → 5,44:1 utk teks putih) |
| `yellowFieldBg` (Isian Ragu OCR) | `#FFF3C4` | Border `#F0B429` | `#92400E` (6,37:1) | Wajib dari `01_ATURAN_DESAIN.md` & PRD 6.4, sangat menyatu dengan palet emas |
| `neutralDisabled` | `#E6E0D3` | Teks `#565B66` | `#565B66` (5,0:1) | Status nonaktif / indikator data belum cukup (asumsi turunan krem) |

---

## 3. Tipografi & Skala Teks

- **Keluarga huruf**: **Plus Jakarta Sans** (tertanam lokal di `assets/fonts/`: Regular 400, Medium 500, SemiBold 600, Bold 700, ExtraBold 800) agar jalan sepenuhnya offline dan sangat dekat dengan huruf sans-serif geometris hangat di seluruh gambar acuan (`195143`, `201602`, `201637`, `201423`).
- **Angka tabular**: Semua angka (skor, persentase, Rupiah, langkah) memakai `FontFeature.tabularFigures()` agar tidak bergeser saat angka menghitung naik.
- **Skala teks** (mengikuti `01_ATURAN_DESAIN.md` & proporsi gambar):
  - `12 sp` (Medium/Regular): label badge, caption `1/5`, `1/12`, keterangan keamanan, metadata target (`201602`, `201657`, `210759`).
  - `14 sp` (Regular/Medium/SemiBold): teks isi, subjudul, label input, tombol standar (`195143`, `201637`, `201445`).
  - `16 sp` (SemiBold/Bold): judul seksi (`Yang akan kamu cek`, `Ringkasan Assesmen`), judul layar AppBar, judul kartu (`201637`, `201423`, `201657`).
  - `20 sp` (Bold): pertanyaan utama (`Jenis Usaha Kamu Apa?`, `Siap untuk mengetahui...`), nama profil (`Angga Esteh`), judul kartu hero (`201602`, `201657`, `201715`, `201637`).
  - `24 sp` (Bold/ExtraBold): sapaan header (`Halo Said!`), judul halaman utama (`Selamat datang`, `Kenali bisnis kamu`) (`195143`, `201602`, `201637`).
  - `32 sp` (ExtraBold): angka skor utama di dalam cincin `ScoreGauge` (`72%` di `201423`, `72/100` di `210759`).
  - `48 sp` (ExtraBold): tampilan angka display besar (mis. headline nominal besar / skor layar penuh, tetap adaptif pada skala 130%).

---

## 4. Jarak, Radius, dan Bayangan

### 4.1 Jarak (Spasi Kelipatan 4 dp)
- Margin horizontal layar: `20 dp` (teramati konsisten di `195143`, `201602`, `201637`, `201657`, `201423`, `201715`).
- Jarak antar seksi utama: `24 dp` (atau `20 dp` di layar padat).
- Jarak antar kartu / daftar item: `12 dp` (`ActionCard`, chip pertanyaan AI, opsi Onboarding 2).
- Padding internal kartu utama (Hero, Skor, Grid container): `16 dp`–`20 dp`.
- Padding internal kartu mini / amber item: `12 dp`–`16 dp`.
- Area sentuh minimum semua elemen interaktif: **48×48 dp** (wajib).

### 4.2 Radius Sudut
- Input teks, tombol utama/sekunder, chip pertanyaan, kartu alert, `ActionCard`, kartu CTA Action Plan: **`12 dp`** (di `201657` tombol besar `14 dp`, di `195143`/`201602`/`201445` `12 dp` → standar `12 dp`, tombol besar `14 dp`).
- Kartu thumbnail 4 aspek (`201637`, `201423`): **`14 dp`**.
- Kartu utama (Hero Beranda `201637`, Kartu Skor `201423`, Kartu Info Profil `201715`, Wadah Grid 4 Aspek): **`20 dp`**.
- Input chat AI (`201445`): **`22 dp`** (kapsul lembut).
- Sheet bawah / lengkungan atas form Login (`195143`) & Sheet Catat: **`24 dp`**.
- Progress pill, status badge (`Cukup Siap`, `Baik`, `Prioritas`), radio dot, indikator aktif: **`999 dp`** (pill penuh).

### 4.3 Bayangan (Elevasi Lembut, Tidak Seragam)
- **Kartu utama / Hero / Skor / Wadah Grid** (`201637`, `201423`): bayangan lembut menyebar `BoxShadow(color: #1F2430 @ 8%, blurRadius: 16, offset: (0, 6))`.
- **Tombol utama & sekunder menonjol** (`201602`, `201657`, `201445`): bayangan halus bawah `BoxShadow(color: #1F2430 @ 12%, blurRadius: 8, offset: (0, 3))` — menghilang/mengecil saat ditekan.
- **Kartu thumbnail pastel & progress bar** (`201637`, `201423`, `201602`): bayangan mikro `BoxShadow(color: #1F2430 @ 10%, blurRadius: 6, offset: (0, 2))`.
- **Kartu sekunder datar** (chip saran AI `201445`, input login `195143`, alert `195143`): **tanpa bayangan**, cukup border `1 dp` `#E4D8BE` atau `#F0B429` (menghindari kartu seragam berbayang di semua tempat).

---

## 5. Spesifikasi Komponen UI

### 5.1 Tombol (`BussnButton`)
Mengacu pada `195143`, `201602`, `201637`, `201657`, `201445`, `201715`, `210759`:
- **Primer**: latar `#F5C242`, teks & ikon `#1F2430` SemiBold `14–15 sp`, tinggi minimal `48 dp` (`52 dp` untuk CTA utama), radius `12 dp`, bayangan lembut. Saat ditekan: skala `0,97` (100 ms) + haptik ringan + warna `#F0B429`.
- **Sekunder Krem** (`Nanti saja` di `201657`): latar `#F7F3EA`, border `#E4D8BE`, teks `#1F2430` / `#565B66`, radius `12 dp`, tinggi minimal `48 dp`.
- **Sekunder Gelap** (`Kembali` di Onboarding 2 `210759`): latar `#1F2430`, teks `#FFFFFF`, radius `12 dp`, tinggi minimal `48 dp`.
- **Memuat (Loading)**: menampilkan indikator putar kecil (`18 dp`) + teks status yang jelas tanpa mengubah tinggi tombol.
- **Nonaktif (Disabled)**: latar `#E6E0D3`, teks `#565B66` (kontras tetap ≥ 4,5:1), tanpa bayangan, tidak merespons sentuhan.

### 5.2 Input Teks & Input Rupiah (`MoneyField`, `YellowField`)
- **Input standar** (`195143`): label di atas kolom (`14 sp` SemiBold `#1F2430`), isian latar krem pasir `#F3E8CD`, radius `12 dp`, border normal `1 dp #E4D8BE`, border fokus `1,5 dp #F0B429`, tinggi minimal `48 dp`.
- **Input Rupiah (`MoneyField`)**: mengikuti gaya input `#F3E8CD` + prefix bold `Rp` (`#1F2430`), format pemisah ribuan titik otomatis (`150.000`), angka tabular, tanpa desimal (sesuai PRD 3.0). *(Asumsi: format Rupiah tidak terlihat langsung sebagai input di 8 gambar, diturunkan 100% dari gaya input `195143`.)*
- **Kolom OCR Ragu (`YellowField`)**: memiliki 3 keadaan (`ok`, `ragu`, `sudah_dicek` sesuai PRD 6.4):
  - `ok`: gaya input normal `#F3E8CD`, border `#E4D8BE`, penanda centang halus.
  - `ragu`: latar `#FFF3C4`, border `1,5 dp #F0B429`, ikon seru `!` dan teks `"Cek ulang"` (`#92400E`), plus tombol/aksi cepat `"Sudah benar"` (area sentuh ≥ 48 dp).
  - `sudah_dicek`: kembali ke warna normal `#F7F3EA` / `#F3E8CD` dengan badge `"Sudah dicek"` warna hijau `#166534` di atas `#DCFCE7`.

### 5.3 Chip (`BussnChip` / `TagChip`)
- Mengacu pada filter chip di `Action plan` (`210759`) dan pil pertanyaan di `AI Consultant` (`201445`):
  - **Filter / Tag Chip**: tinggi minimal `48 dp` (area sentuh) dengan visual pil radius `999 dp` atau `10 dp`; aktif berlatar `#F5C242` border `#F0B429` teks `#1F2430` SemiBold; nonaktif berlatar `#F7F3EA` border `#E4D8BE` teks `#565B66`. Mendukung varian tag transaksi (`Usaha`, `Pribadi`, `Belum ditag`) lengkap dengan ikon + teks (tidak mengandalkan warna saja).
  - **Prompt Chip** (`201445`): pil lebar penuh berlatar `#F7F3EA`, border `#D5CCB8`, radius `12 dp`, teks rata tengah/kiri.

### 5.4 Kartu (`BussnCard`, `ReceiptCard`, `ProblemCard`, `ActionCard`)
- **Kartu Krem Utama** (`201637`, `201423`): latar `#F7F3EA`, radius `20 dp`, bayangan lembut.
- **Kartu Amber Organik** (`201715`, `210759`): latar `#FFAF2A` dengan lukisan kurva & lingkaran organik `#FFC256`/`#FFCA73` via `CustomPainter`, radius `16–20 dp`. Dipakai pada:
  - **`ProblemCard`** (`AI Consultant 5` di `210759`): judul masalah, lencana severity (ikon + teks, mis. `Tinggi` / `Sedang` / `Perlu Diperbaiki` dengan kontras ≥ 4,5:1), angka pemicu tabular, dan tombol aksi `"Jadikan langkah"` (min 48 dp).
  - **`ActionCard`** (`Action plan` di `210759`): ikon, judul langkah, pil status (`Belum mulai`, `Sedang jalan`, `Selesai`) + penanda `"Terverifikasi data"` (ikon centang + teks), target tanggal, dan animasi centang saat berubah ke selesai.
- **`ReceiptCard`** (khusus struk & ringkasan transaksi): tidak muncul di 8 gambar acuan → diturunkan dari gaya kertas hangat BussnApp (`#FFFDF7` dengan border `#E4D8BE`, tepi sobekan zig-zag/scallop di atas & bawah lewat `CustomClipper`/`CustomPainter`, header aksen krem `#F3E8CD` & garis putus-putus `#D8CCA8`, angka tabular). *(Dicatat sebagai asumsi.)*

### 5.5 Komponen Khas Diagnosis
- **`ScoreGauge`** (`201423`, `210759` AI Insight 4):
  - Mengikuti gambar acuan: **cincin melingkar penuh (`360°`, sudut mulai -90° / jam 12, ujung membulat)** dengan track `#E5DEC9`, lebar garis `12–14 dp`, warna busur mengikuti rentang skor (`0–39` `#D64545`, `40–59` `#EE8A2B`, `60–79` `#F5C242`, `80–100` `#1F7A1D`).
  - Di tengah cincin: angka skor besar tabular (`72` atau `72%`, menghitung naik 600 ms), sublabel `Skor Kesiapan`, dan pil kategori teks (`Belum Siap` / `Perlu Perbaikan` / `Cukup Siap` / `Siap Berkembang`) dengan warna & ikon sesuai kategori.
- **`ConfidenceBadge`** (PRD 6.4, diturunkan dari pil status `201423` & `210759`):
  - Pil interaktif (tinggi area sentuh ≥ 48 dp) menampilkan ikon + label level (`Rendah`, `Sedang`, `Tinggi`) + alasan singkat (mis. `"Sedang: 28 hari data"`).
  - Warna: Rendah (`#FFEDD5` / `#C2410C`), Sedang (`#FEF3C7` / `#92400E`), Tinggi (`#DCFCE7` / `#166534`). Saat diketuk membuka detail/sheet penjelasan 4 komponen keyakinan. *(Asumsi: tidak ada badge confidence spesifik di 8 gambar acuan; bentuk pil diturunkan dari `Cukup Siap`/`Baik` di `201423`.)*
- **`IndicatorBar`** (`AI Consultant 4` di `210759`):
  - Baris dengan ikon kategori di kiri, nama indikator + nilai tabular `80/100` di atas, dan bilah horizontal radius penuh (`height 10 dp`, track `#E6DEC8`, fill sesuai warna kategori skor).
  - Mendukung keadaan **data belum cukup**: bilah abu-krem `#E6E0D3` tanpa fill warna + keterangan syarat (mis. `"Butuh 14 hari catatan"`).
- **`EmptyState`, `Skeleton`, & `DisclaimerBanner`**:
  - **`EmptyState`**: ilustrasi vektor `CustomPainter` bernuansa emas-krem (`#FFE093`, `#F5C242`, `#1F2430`), judul singkat, satu kalimat penjelas ber-sapa `"kamu"`, dan satu tombol CTA primer.
  - **`Skeleton`**: kotak placeholder bernuansa krem hangat (`#EFE6D3` ↔ `#F9F5EC` shimmer halus; berhenti bergerak saat `disableAnimations` aktif).
  - **`DisclaimerBanner`**: kotak krem lembut `#F3E8CD` dengan border kiri/keliling `#F0B429`, ikon info `#92400E`, dan teks wajib persis: `"Skor ini pemandu kesiapan usaha, bukan penilaian kelayakan kredit."`

### 5.6 Navigasi Bawah (`BussnBottomNav`)
- **Acuan gambar** (`201637`, `201657`, `201423`, `201715`): bilah bawah warna krem `#F1E7D1`, ikon outline bulat tebal `#1F2430`, dengan **tonjolan kurva melengkung ke atas + aura sinar emas `#FFE093`** yang berpindah mengikuti tab aktif. Gambar memperlihatkan 3 tab (Beranda, Readiness, Profil).
- **Kebutuhan `TASK_1.md` & PRD 6.2**: **5 menu navigasi bawah** (`Beranda`, `Laporan`, `Catat`, `Diagnosis`, `Profil`) dengan **tombol tengah `Catat` menonjol** dan **indikator aktif yang bergeser**.
- **Sintesis desain**: Mempertahankan permukaan bilah `#F1E7D1`, ikon garis `#1F2430`, aura sinar emas `#FFE093`, dan **indikator aktif bergeser mulus** (kurva/pil emas `#F5C242` + glow lembut yang meluncur ke tab terpilih), dengan 5 menu lengkap dan tombol tengah **Catat** menonjol berbentuk tombol bundar/kapsul emas `#F5C242` terangkat di tengah (border `#F1E7D1`, bayangan lembut, ukuran 56×56 dp, animasi tekan skala 0,97).

### 5.7 Ikon & Ilustrasi
- **Ikon**: Outline membulat dengan ketebalan medium-tebal berwarna `#1F2430` (seperti ikon rumah, clipboard, profil, panah, pesawat kertas di `201637`, `201445`, `201715`), menggunakan Material Rounded Icons (`Icons.*_rounded`) & `CustomPainter` — **tanpa emoji**.
- **Ilustrasi**:
  - Gaya ilustrasi vektor di kartu 4 aspek (`201637`, `201423`) dan maskot robot (`201445`): bentuk bersih dengan garis `#1F2430`, isian putih/abu lembut, dan sorotan emas `#F5C242` / `#FFE093` ditambah garis kilau (sparkle lines) di tepi.
  - Aksen latar: motif kelopak/sinar kuning pastel (`#FFE093` @ 30–50%) lembut di sudut layar (`195143`, `201637`, `201657`).
  - Di Task 1, ilustrasi pada `EmptyState`, logo `BussnApp`, dan latar bermotif organik dibangun dengan `CustomPainter` agar ringan dan 60 fps.

---

## 6. Susunan Tiap Layar Acuan

1. **Login (`195143.png`)**: Header putih + logo & kelopak emas kanan atas → judul & subjudul → panel krem `#F7F3EA` melengkung di atas berisi (opsional alert terkunci) + Email + Kata Sandi + pesan error + tombol CTA emas + link Daftar + divider + catatan keamanan.
2. **Onboarding 1 (`201602.png`)**: Back + 5 segmen progress → ilustrasi toko + judul & subjudul → sub-judul pertanyaan → grid 4+1 kartu kategori emas mengelilingi lingkaran tengah → tombol `Lanjut` + teks `1/5`.
3. **Onboarding 2 (`210759.png`)**: Back + 5 segmen progress (2 aktif) → ilustrasi kalender → judul & subjudul → 4 kartu opsi radio krem pasir → baris 2 tombol: `Kembali` (gelap `#1F2430`) + `Lanjut` (emas `#F5C242`).
4. **Beranda (`201637.png`)**: Header krem `#F1E7D1` berlekuk dengan logo, `Halo Said!`, & avatar kanan → kartu Hero CTA di atas latar gradien emas-krem → seksi `Yang akan kamu cek` (grid 2×2) → seksi `Yang akan kamu dapat` → navigasi bawah.
5. **Intro Readiness (`201657.png`)**: Back + `Readiness Check` + 12 segmen progress → ilustrasi tengah → judul & paragraf rata tengah → tombol primer + tombol sekunder + `1/12` → navigasi bawah.
6. **Hasil Readiness (`201423.png`)**: Back + judul → kartu skor (cincin 360° kiri + ringkasan kanan) → `Ringkasan Assesmen` (grid 2×2 persentase + pil status) → kartu CTA `Lihat Action Plan` → navigasi bawah.
7. **AI Consultant & Chat (`201445.png`, `210759.png`)**: Latar gradien krem-emas → header → maskot robot lingkaran kuning → judul, CTA analisis, 3 chip pertanyaan (atau gelembung chat / progress checklist 10–100%) → input chat kapsul di bawah.
8. **AI Insight, Detail Analisis, Rekomendasi, Action Plan (`210759.png`)**: Header → cincin skor + daftar `IndicatorBar` + daftar fokus bernomor → Detail dengan dropdown emas + kartu masalah amber organik + kartu dampak → daftar kartu rekomendasi amber → daftar `ActionCard` amber dengan filter chip horizontal.
9. **Profil (`201715.png`)**: Header → avatar bulat besar → nama + handle → tombol `Edit` → divider → kartu amber organik berisi 4 baris info usaha → navigasi bawah.

---

## 7. Perbedaan dengan `01_ATURAN_DESAIN.md` Lama & Daftar Asumsi

### Perbedaan Tampilan (Diperbarui Mengikuti Gambar)
1. **Palet warna utama**: Dari hijau dingin (`#1B7F5C`, latar `#F7F8F6`, header `#0F3D2E`) berubah ke **emas-amber & krem hangat** (`#F5C242`, `#F0B429`, `#FFAF2A`, latar `#FFFDF7` / `#F7F3EA`, nav `#F1E7D1`, teks `#1F2430`).
2. **Bentuk `ScoreGauge`**: Dari busur setengah lingkaran (`180°`) berubah menjadi **cincin melingkar penuh (`360°`)** sesuai `201423.png` dan `210759.png`.
3. **Kartu sorotan**: Ditambahkan gaya kartu amber organik `#FFAF2A` dengan motif kurva `#FFC256` untuk profil usaha, `ProblemCard`, dan `ActionCard`.

### Asumsi (Bagian yang Tidak Terlihat di 8 Gambar Acuan)
1. **Navigasi bawah 5 menu + tombol Catat menonjol**: Gambar acuan hanya menampilkan 3 tab; untuk memenuhi `TASK_1.md` Langkah 4 & PRD 6.2, dibangun 5 menu (`Beranda`, `Laporan`, `Catat`, `Diagnosis`, `Profil`) memakai palet `#F1E7D1`, glow `#FFE093`, dan indikator aktif bergeser dari gambar acuan, dengan tombol tengah `Catat` menonjol berwarna `#F5C242`.
2. **`ReceiptCard` (kartu sobekan struk)**: Tidak ada layar struk pada 8 gambar acuan; diturunkan dari palet kertas krem `#FFFDF7`, header `#F3E8CD`, border `#E4D8BE`, tepi sobekan atas-bawah, dan angka tabular.
3. **`MoneyField` (input Rupiah) & `YellowField` (kolom OCR ragu)**: Tidak muncul langsung di gambar acuan; diturunkan dari gaya kolom input `195143.png` (`#F3E8CD`, radius `12 dp`, border fokus `#F0B429`) dengan isian ragu `#FFF3C4` sesuai PRD 6.4.
4. **`ConfidenceBadge` & `EmptyState` & `Skeleton`**: Tidak tampil eksplisit di 8 gambar; diturunkan dari pil status (`201423.png`), gaya ilustrasi vektor garis `#1F2430` + emas `#F5C242`/`#FFE093` (`201637.png`), dan warna krem hangat `#EFE6D3`.
5. **Kontras teks tombol & teks redup**: Gambar acuan memakai teks putih di beberapa tombol emas (`195143`, `201602`, `201715`) dan abu `#8F9197` untuk subjudul yang gagal kontras 4,5:1; di implementasi distandarkan ke `#1F2430` (mengikuti tombol di `201637`, `201657`, `201445`) dan `#565B66` agar wajib kontras ≥ 4,5:1 terpenuhi di seluruh aplikasi.
6. **Layar `/galeri`**: Dirancang sebagai katalog interaktif seluruh fondasi visual & gerak Task 1, termasuk saklar "Kurangi animasi", tombol "Putar ulang animasi", dan pratinjau langsung seluruh komponen dalam keadaan normal/kosong/memuat/galat/ragu.

---

## 8. Hasil Perbandingan Visual `/galeri` vs Gambar Acuan & Perbaikan

Tangkapan layar render nyata `/galeri` pada ukuran ponsel `390×844` (@2x) dan uji layar kecil `320×640` skala teks `130%` dibandingkan langsung dengan 8 gambar acuan di `docs/reeferensi/`:

| No | Perbedaan / Temuan | Sumber Acuan | Perbaikan yang Dilakukan |
|---|---|---|---|
| 1 | Karakter simbol (`•`, `°`, `→`) sempat tampil rusak (`â€¢`) akibat pengodean ulang | Seluruh layar | Diperbaiki ke UTF-8 murni pada `dummy.dart`, `gallery_screen.dart`, dan `score_gauge.dart`. |
| 2 | `ScoreHeroCard` menumpuk vertikal pada lebar 390 dp sehingga belum mirip tata letak berdampingan (cincin kiri, ringkasan kanan) | `201423.png`, `210759.png` | Ambang batas responsif disesuaikan (`maxWidth < 280` atau `textScale > 1.22`) sehingga tampil horizontal seperti acuan pada layar ponsel standar dan tetap otomatis menumpuk aman di layar sempit 320 dp / skala 130%. |
| 3 | Teks bantuan `MoneyField` terpotong elipsis (`...`) di baris pertama | Aturan tanpa teks terpotong | Ditambahkan `helperMaxLines: 2` dan `errorMaxLines: 3` di `MoneyField` dan `BussnTheme.inputDecorationTheme`. |
| 4 | Label `Catat` pada navigasi bawah duduk sedikit lebih rendah dibanding 4 label lainnya & ikon `Beranda` memakai fill penuh (acuan memakai outline) | `201637.png`, `201423.png`, `201715.png` | Seluruh 5 label disejajarkan pada garis dasar yang sama (`bottom: 11 dp`) dan ikon navigasi diselaraskan ke gaya outline membulat `#1F2430`. |
| 5 | Kontras `BussnSkeletonCard` terlalu tipis di atas latar kartu `#F7F3EA` | Aturan visibilitas keadaan memuat | Diperjelas ke `#E3D8BF` ↔ `#F3ECDC` agar jelas terbaca namun tetap hangat. |
| 6 | Potensi overflow pada pil `ProblemCard`, `ActionCard`, `ScoreGauge`, `TagChip`, `YellowField`, dan header di layar 320 dp skala 130% | Kriteria selesai `TASK_1.md` | Seluruh pil dibungkus `Flexible` dan baris bawah memakai `Wrap`; terverifikasi 0 overflow lewat `flutter test`. |
| 7 | Bagian yang masih disengaja berbeda dari gambar acuan | `195143.png`, `201602.png`, `201637.png`, `201423.png` | (a) Teks tombol primer memakai `#1F2430` (bukan putih) dan teks redup `#565B66` agar lolos kontras wajib ≥ 4,5:1; (b) Navigasi bawah memiliki 5 menu + tombol `Catat` menonjol sesuai `TASK_1.md` & PRD (gambar acuan hanya 3 tab); (c) Ilustrasi 3D di Onboarding/Profil belum memakai aset gambar bitmap karena Task 1 fokus fondasi komponen & CustomPainter. |

---

## 9. Tambahan Task 6 — Poles Visual ("Buku Kas Emas", Palet Dasar Acuan)

Sesuai arahan pengguna (24-12-2026) di [docs/brainstorming_poles.md](file:///d:/BussnApp/docs/brainstorming_poles.md), seluruh palet warna dasar acuan dipertahankan tanpa menambahkan warna baru di luar gambar referensi; tambahan hanya berupa turunan tepi *keycap*, garis pemisah halus, dan gradasi dalam satu keluarga warna:

| Kategori | Token / Kelas | Nilai Hex / Spesifikasi | Fungsi |
|---|---|---|---|
| **Tepi *Keycap* & Garis Tipis** | `primaryLip` | `#D9A227` | Tepi bawah solid 4 dp tombol & tile emas |
| | `primaryHighlight` | `#FAD565` | Puncak busur `ScoreGauge` & kilau ringan |
| | `amberLip` | `#E3931C` | Tepi bawah solid `OrganicAmberCard` |
| | `creamLip` | `#E2D5B8` | Tepi bawah solid tombol sekunder krem & keypad |
| | `pastelLip` | `#EFCB63` | Tepi bawah solid tile pastel `#FFE093` |
| | `hairline` | `#ECE3CE` | Garis pemisah 1 px di dalam `HairlineGroup` |
| | `glowWarm` | `#FFE9B0` | Pendar radial lembut di pojok latar `BussnWarmCanvas` |
| **Gradasi Satu Keluarga (`BussnGradients`)** | `goldFace` / `goldPressed` | `#F9CF5C`→`#F5C242` / `#F5C242`→`#F0B429` | Muka tombol & tile utama |
| | `pageWarm` | `#FFFDF7`→`#F9F2E2` | Latar kanvas kertas hangat |
| | `aiGlow` | `#FFFDF7`→`#FDF3D8`→`#FFE7A6` | Latar vertikal lembut Konsultasi AI (`201445.png`) |
| | `amberFace` | `#FFB83D`→`#FFAF2A` | Muka kartu sorotan `OrganicAmberCard` (`201715.png`) |
| **Bayangan & Tipografi** | `BussnShadows.keycap` / `soft` | Lapis lip `(0,4)` blur 0 + ambient `(0,8)` blur 14; kartu lembut `(0,10)` blur 24 | Pengganti kartu datar seragam |
| | `h2_24`, `h3_20`, `h1_32`, `display48` | Berat `w800`, `letterSpacing` `-0.3` s.d. `-1.0` | Hierarki judul & angka lebih tegas |
| **Komponen & Aset Baru** | `BussnIllustration`, `SunburstGlow`, `CelebrationBurst`, `HairlineGroup`, `DemoModeBar`, `OrganicAmberRow` | 24 aset PNG transparan (`assets/illustrations/`, total 2,40 MB) | Mengganti ikon generik, blob acak, & sup kartu seragam |

