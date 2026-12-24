# Audit Visual & Usulan Arah Desain — BussnApp (Task 6, Tahap A)

**Peran Peninjau:** Senior Product Designer & Flutter Engineer  
**Objek Audit:** 24 tangkapan layar aktual (`780×1688 px`, `@2x` logis `390×844 dp` dengan font lokal `Plus Jakarta Sans` & `MaterialIcons`) dibandingkan langsung terhadap 8 gambar acuan Figma di `docs/reeferensi/` serta pedoman `01_ATURAN_DESAIN.md` dan `TASK_6.md`.  
**Arsip Screenshot Awal (Sebelum Poles):** [docs/screenshots/sebelum/](file:///d:/BussnApp/docs/screenshots/sebelum)  
**Status Kode:** Tahap A hanya kritik & arah desain — belum ada satu baris pun kode di `frontend/` yang diubah.

---

## 1. Ringkasan Eksekutif

Aplikasi BussnApp dari Task 1–5 sudah **berfungsi stabil, rapi secara fungsional, dan patuh aturan aksesibilitas dasar**. Namun saat seluruh 24 layar dilihat berdampingan sebagai sebuah produk nyata, muncul kesenjangan kualitas visual yang jelas: **aplikasi terasa seperti prototipe fungsional yang dibungkus kartu-kartu seragam, bukan produk finansial UMKM yang berkarakter, hangat, dan bikin percaya diri.**

Skor rata-rata awal seluruh layar berada di angka **5,9 / 10**:
- **Kekuatan yang patut dipertahankan:** Palet krem kertas kas (`#FFFDF7` / `#F7F3EA`) + aksen emas hangat (`#F5C242`), bahasa sapaan santai (`"kamu"`), angka tabular, komponen khusus OCR (`YellowField`), serta navigasi bawah 4-tab + notch organik yang akrab dengan gambar acuan.
- **Kelemahan terbesar yang wajib dibenahi di Tahap B:**
  1. **"Sup Kartu Seragam" (*Card Soup*)** — hampir seluruh layar menumpuk kotak krem `#F7F3EA` + border `1 dp` `#E4D8BE` yang identik, sehingga mata tidak langsung tahu mana satu fokus utama layar.
  2. **Pola Generik / AI Slop** — latar blob 4-kapsul miring + setengah lingkaran krem yang diulang mentah di banyak layar (`BussnWarmCanvas`), pemakaian berlebihan `OrganicAmberCard` hingga kehilangan fungsi sorotan, tombol kuning datar tanpa kedalaman taktil, serta chip QA/debug (`Isi | Hari ke-1 | Memuat | Galeri`, `Normal | Galat | Terkunci`, `Isi | Memuat | Kosong`) yang "bocor" mencuri ruang paling atas layar.
  3. **Cacat Tata Letak & Data Nyata di Screenshot** — teks duplikat `"Sedang: Sedang: 28 hari..."`, nominal Rupiah di Daftar Transaksi jatuh ke baris kedua rata kiri, 3 baris chip di Laporan memakan 30% atas layar, dua tombol shutter sekaligus di Scan Struk, border ganda di 7 Indikator Diagnosis, serta handle profil tidak konsisten (`Kedai Minuman Said` vs `@warungkopisenja`).
  4. **Gerak yang Masih Terasa Statis** — belum ada transisi `Hero` lintas layar, belum ada header menyusut (*collapsing Sliver header*) saat digulir, dan grafik/meteran masih tampil kaku saat masuk layar.

---

## 2. Matriks Nilai Visual Awal (1–10 per Layar)

Kriteria penilaian:
- **Hierarki:** Kejelasan 1 fokus utama dalam 1 detik pertama.
- **Penempatan:** Ritme ruang napas, variasi komposisi (tidak serba kartu), keterbacaan *above the fold*.
- **Warna:** Kedalaman palet, pembedaan fokus vs latar, kesetiaan pada acuan tanpa pucat/monoton.
- **Huruf:** Skala tegas (judul besar vs isi vs angka tabular), keterbacaan & penyelarasan angka.
- **Gerak:** Kualitas transisi, *feedback* sentuh, dinamika scroll, dan momen perayaan/mikro-interaksi.

| # | Layar & Bukti Screenshot | Acuan Utama | Hierarki | Penempatan | Warna | Huruf | Gerak | Rata-rata | Catatan Tajam |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| 1 | **Splash** ([01_splash.png](file:///d:/BussnApp/docs/screenshots/sebelum/01_splash.png)) | Turunan `195143` & `201637` | 6 | 6 | 5 | 6 | 5 | **5,6** | Latar terlalu kosong dengan blob pojok kanan-atas yang terasa seperti template AI; tidak ada momen brand hijau-emas yang berkesan. |
| 2 | **Onboarding (3 Layar)** ([02_onboarding.png](file:///d:/BussnApp/docs/screenshots/sebelum/02_onboarding.png)) | `201602`, `201657` | 6 | 6 | 6 | 6 | 5 | **5,8** | Ilustrasi masih berupa lingkaran krem dengan 1 ikon Material datar; latar blob identik dengan Splash sehingga terasa generik. |
| 3 | **Login** ([03_login.png](file:///d:/BussnApp/docs/screenshots/sebelum/03_login.png)) | `195143` | 6 | 5 | 7 | 7 | 5 | **6,0** | **Cacat utama:** 3 chip simulasi `Normal \| Galat \| Terkunci` nongol terang-terangan di atas form, merusak ketenangan acuan `195143` dan menurunkan rasa produk jadi. |
| 4 | **Daftar** ([04_daftar.png](file:///d:/BussnApp/docs/screenshots/sebelum/04_daftar.png)) | Turunan `195143` | 6 | 6 | 6 | 7 | 5 | **6,0** | Cukup rapi, namun header terlalu kaku dan kurang menyatu dengan lengkungan kertas form serta motif kelopak emas halus di `195143`. |
| 5 | **Setup Profil Usaha (5 Langkah)** ([05_setup.png](file:///d:/BussnApp/docs/screenshots/sebelum/05_setup.png)) | `201602`, `210759` | 7 | 6 | 7 | 7 | 6 | **6,6** | Progres 5 pil dan tombol kategori sudah cukup dekat ke `201602`, tetapi kartu kategori masih 4 kotak persegi seragam (belum punya karakter kurva/ikon khusus) & latar blob mengulang pola sama. |
| 6 | **Beranda (Isi)** ([06_beranda.png](file:///d:/BussnApp/docs/screenshots/sebelum/06_beranda.png)) | `201637`, `201423` | 5 | 5 | 6 | 6 | 6 | **5,6** | **Krusial:** Chip preview `Isi \| Hari ke-1 \| Memuat \| Galeri` memakan ruang atas sehingga `Pintasan cepat` terpotong nav bawah; bug teks duplikat `"Sedang: Sedang: 28 hari..."`; avatar kotak biru tua datar tampak asing dari palet krem-emas; belum ada collapsing header atau hero score ring. |
| 7 | **Beranda (Hari Pertama / Kosong)** ([07_beranda_hari1.png](file:///d:/BussnApp/docs/screenshots/sebelum/07_beranda_hari1.png)) | `201637` | 6 | 6 | 6 | 6 | 5 | **5,8** | Lebih lega daripada Beranda Isi, tetapi masih membawa baris chip dev di atas dan kartu langkah awal terlihat seperti daftar kotak biasa tanpa progres visual yang memotivasi. |
| 8 | **Kamera Scan Struk** ([08_scan_struk.png](file:///d:/BussnApp/docs/screenshots/sebelum/08_scan_struk.png)) | Turunan `01_ATURAN_DESAIN` | 5 | 4 | 5 | 6 | 6 | **5,2** | Area viewfinder gelap terlalu kosong dengan kartu struk mini mengambang di tengah; **redundan parah:** ada tombol shutter bulat sekaligus tombol kuning lebar `"Ambil Foto & Pindai Struk"` tepat di bawahnya. |
| 9 | **Konfirmasi Struk OCR** ([09_konfirmasi_struk.png](file:///d:/BussnApp/docs/screenshots/sebelum/09_konfirmasi_struk.png)) | Turunan `01_ATURAN_DESAIN` | 7 | 6 | 7 | 7 | 5 | **6,4** | Penanda kuning `YellowField` & tombol `"Simpan (2 perlu dicek)"` jelas, tetapi pemicu uji struk dobel muncul **2 kali** (chip atas & tombol bawah penuh) dan pratinjau struk belum terasa seperti kertas struk asli (ujung gerigi/thermal). |
| 10 | **Penjualan Cepat** ([10_penjualan_cepat.png](file:///d:/BussnApp/docs/screenshots/sebelum/10_penjualan_cepat.png)) | Turunan `01_ATURAN_DESAIN` | 6 | 4 | 6 | 7 | 6 | **5,8** | **Tata letak boros:** 4 chip preset (`Es Teh Jumbo`, dst.) menumpuk 4 baris vertikal di atas keypad, menyempitkan ruang napas nominal utama. Nominal besar belum terasa sebagai "panggung utama" kasir cepat. |
| 11 | **Catat Pengeluaran (10 Kategori)** ([11_pengeluaran.png](file:///d:/BussnApp/docs/screenshots/sebelum/11_pengeluaran.png)) | Turunan `01_ATURAN_DESAIN` | 6 | 5 | 5 | 6 | 5 | **5,4** | Semua bagian dibungkus kartu seragam krem; 10 kategori terlihat monoton tanpa pembeda visual kategori utama vs tambahan. |
| 12 | **Rekap Harian** ([12_rekap_harian.png](file:///d:/BussnApp/docs/screenshots/sebelum/12_rekap_harian.png)) | Turunan `01_ATURAN_DESAIN` | 6 | 5 | 6 | 6 | 5 | **5,6** | Formulir penuh kotak kartu seragam; angka ringkasan masuk/keluar/selisih belum jadi komposisi editorial yang langsung terbaca dalam sekejap. |
| 13 | **Impor CSV (Pratinjau & Tag Massal)** ([13_impor_csv.png](file:///d:/BussnApp/docs/screenshots/sebelum/13_impor_csv.png)) | Turunan `01_ATURAN_DESAIN` | 6 | 5 | 5 | 6 | 5 | **5,4** | Setiap baris pratinjau CSV jadi kartu terpisah yang gemuk — padahal tabel/daftar bergaris tipis (*hairline ledger*) jauh lebih padat informasi dan terasa seperti alat pembukuan pro. |
| 14 | **Daftar Transaksi** ([14_transaksi.png](file:///d:/BussnApp/docs/screenshots/sebelum/14_transaksi.png)) | Turunan `01_ATURAN_DESAIN` | 5 | 4 | 6 | 5 | 5 | **5,0** | **Cacat parah keterbacaan:** `Wrap` memaksa nominal `-Rp395.000`, `+Rp215.000`, `+Rp270.000` turun ke baris 2 rata kiri, sedangkan `-Rp140.000` tetap di kanan baris 1! Pola *ledger* finansial rusak total. |
| 15 | **Katalog Produk** ([15_katalog.png](file:///d:/BussnApp/docs/screenshots/sebelum/15_katalog.png)) | Turunan `01_ATURAN_DESAIN` | 6 | 5 | 6 | 6 | 5 | **5,6** | Redundan tombol `Stok` di AppBar kanan-atas dan `Cek Stok` di kiri-bawah; kartu produk identik tanpa pembeda visual margin sehat vs margin tipis, belum ada *Hero* ke Form Produk. |
| 16 | **Form Produk & Resep** ([16_form_produk.png](file:///d:/BussnApp/docs/screenshots/sebelum/16_form_produk.png)) | Turunan `01_ATURAN_DESAIN` | 6 | 6 | 6 | 6 | 5 | **5,8** | Fungsional & aman, tetapi komposisi masih berupa form kartu standar tanpa pratinjau margin/harga jual yang hidup di bagian atas. |
| 17 | **Daftar Stok** ([17_stok.png](file:///d:/BussnApp/docs/screenshots/sebelum/17_stok.png)) | Turunan `201715` | 5 | 5 | 5 | 6 | 5 | **5,2** | **Penyalahgunaan komponen:** 3 item stok tipis menumpuk 3 kartu `OrganicAmberCard` raksasa berwarna oranye mencolok berturut-turut, membuat mata lelah dan menyamarkan urgensi stok paling kritis. |
| 18 | **Laporan Keuangan** ([18_laporan.png](file:///d:/BussnApp/docs/screenshots/sebelum/18_laporan.png)) | `201715`, `201423` | 5 | 4 | 6 | 6 | 5 | **5,2** | **Krusial:** 3 baris chip penuh (`Laba Rugi/Arus Kas/Neraca` + `Des/Nov/Okt/3 Bulan` + `Isi/Memuat/Kosong`) menyita ~30% layar atas sebelum angka pertama muncul! Baris Laba Rugi sebaiknya format buku besar (*statement sheet*), bukan tumpukan kartu. |
| 19 | **Pratinjau PDF Laporan** ([19_laporan_pdf.png](file:///d:/BussnApp/docs/screenshots/sebelum/19_laporan_pdf.png)) | Turunan `01_ATURAN_DESAIN` | 7 | 7 | 7 | 7 | 5 | **6,6** | Salah satu layar paling rapi (kertas putih dengan header jelas & disclaimer utuh), bisa dipoles dengan kesan lembar dokumen resmi (kop daun-emas halus + stempel status data). |
| 20 | **Diagnosis & Skor** ([20_diagnosis.png](file:///d:/BussnApp/docs/screenshots/sebelum/20_diagnosis.png)) | `201423`, `210759` | 6 | 5 | 6 | 6 | 6 | **5,8** | **Dua cacat nyata:** (1) teks duplikat `"Sedang: Sedang: 28 hari..."`; (2) `_ExpandableIndicatorTile` membungkus `IndicatorBar` (yang sudah berbentuk kartu ber-border) ke dalam kartu ber-border lagi → **kotak ganda konsentris**! |
| 21 | **Action Plan (5 Kartu)** ([21_action_plan.png](file:///d:/BussnApp/docs/screenshots/sebelum/21_action_plan.png)) | `210759` | 6 | 5 | 5 | 6 | 6 | **5,6** | Seluruh kartu memakai `OrganicAmberCard` oranye penuh bertumpuk sehingga tidak ada beda antara prioritas utama (#1) dan tugas biasa; kurang terasa seperti rencana kerja terstruktur dengan progres nyata. |
| 22 | **Growth Plan** ([22_growth.png](file:///d:/BussnApp/docs/screenshots/sebelum/22_growth.png)) | `201657`, `210759` | 6 | 6 | 6 | 6 | 5 | **5,8** | Konten baik & disclaimer lengkap, tetapi peta 3 tahap pertumbuhan terlihat datar seperti daftar kartu teks biasa (belum terasa seperti jalur/timeline bertahap). |
| 23 | **Konsultasi AI (Chat)** ([23_chat_ai.png](file:///d:/BussnApp/docs/screenshots/sebelum/23_chat_ai.png)) | `201445`, `210759` | 7 | 7 | 7 | 7 | 6 | **6,8** | Paling dekat dengan acuan `201445`, namun ikon robot masih ikon Material biasa dalam lingkaran kuning (belum maskot ilustratif ramah seperti di acuan) dan gelembung chat belum punya ritme tipografi yang lega. |
| 24 | **Profil & Pengaturan** ([24_profil.png](file:///d:/BussnApp/docs/screenshots/sebelum/24_profil.png)) | `201715` | 6 | 6 | 6 | 6 | 5 | **5,8** | **Bug konsistensi:** nama `Kedai Minuman Said` namun subjudul `Said • @warungkopisenja`. Bagian izin AI, ekspor, reset demo, dan hapus akun masih terlihat seperti daftar kartu terpisah daripada grup pengaturan bersekat tipis (*grouped settings list*). |

**Rata-rata Keseluruhan Awal:** Hierarki **6,0** · Penempatan **5,3** · Warna **6,0** · Huruf **6,3** · Gerak **5,3** → **Total 5,8 / 10**.

---

## 3. Bedah Bagian Generik, Membosankan, & "AI Slop" (Beserta Bukti)

1. **Blob Latar Berulang (`BussnWarmCanvas`) — Klasik *AI Slop***
   - *Bukti:* `01_splash.png`, `02_onboarding.png`, `05_setup.png`, `22_growth.png`, `24_profil.png`.
   - *Alasan:* Bentuk 4 kapsul "+" miring pudar di pojok kanan-atas dan setengah lingkaran krem raksasa di kiri-tengah diulang mentah di hampir semua layar. Di acuan `195143.png`, ornamen itu adalah **kelopak botani emas** yang tajam, hanya hadir sebagai bingkai halus di header login — bukan wallpaper acak di seluruh aplikasi.
2. **Sup Kartu Seragam (*Uniform Card Soup*)**
   - *Bukti:* `11_pengeluaran.png`, `12_rekap_harian.png`, `13_impor_csv.png`, `14_transaksi.png`, `15_katalog.png`, `17_stok.png`, `18_laporan.png`, `24_profil.png`.
   - *Alasan:* Hampir setiap elemen dibungkus `Container(color: #F7F3EA, border: 1px #E4D8BE, radius: 16–20)`. Akibatnya seluruh layar tampak rata tanpa kontras kepadatan: daftar transaksi, tabel laporan, dan menu pengaturan semua berbentuk kartu gemuk yang sama.
3. **Inflasi `OrganicAmberCard` (Semua Jadi Oranye = Tidak Ada yang Menonjol)**
   - *Bukti:* `17_stok.png` (3 kartu oranye raksasa bertumpuk), `21_action_plan.png` (seluruh 5 tugas oranye penuh), `18_laporan.png`, `20_diagnosis.png`, `22_growth.png`, `24_profil.png`.
   - *Alasan:* Di gambar acuan `201715.png`, kartu oranye organik hanyalah **1 jangkar sorotan utama** per layar. Saat ditumpuk 3–5 kali dalam satu layar, bobot visualnya terlalu berat dan membutakan hierarki.
4. **Kontrol QA / Mode Preview "Bocor" ke Antarmuka Utama**
   - *Bukti:* `03_login.png` (`Normal | Galat | Terkunci`), `06_beranda.png` (`Isi | Hari ke-1 | Memuat | Galeri`), `18_laporan.png` (`Isi | Memuat | Kosong`), `09_konfirmasi_struk.png` (dua tombol uji struk dobel).
   - *Alasan:* Chip pengubah keadaan ditaruh mencolok di bagian teratas layar utama. Ini langsung membuat produk terasa seperti *prototype demo*, memotong ruang *above the fold*, dan menduplikasi kontrol yang semestinya ringkas di ikon/menu demo atau sheet ganti skenario.
   - *Catatan Kompatibilitas Task 5:* Semua pemicu demo & teks tombol yang diuji oleh test Task 5 tetap dijaga agar 100% berfungsi dan dapat diakses, hanya saja ditata secara elegan (mis. bar skenario ringkas satu baris atau aksi ikon di AppBar tanpa menggeser konten hero).
5. **Cacat Teknis Visual yang Menurunkan Kepercayaan Finansial**
   - Teks duplikat `"Sedang: Sedang: 28 hari data tercatat"` di `ConfidenceBadge` (`06_beranda.png`, `20_diagnosis.png`).
   - Nominal Rupiah di `14_transaksi.png` terlempar ke baris 2 rata kiri karena `Wrap`, merusak keterbacaan kolom angka.
   - Kotak ganda konsentris pada 7 Indikator di `20_diagnosis.png` (`_ExpandableIndicatorTile` membungkus `IndicatorBar`).
   - Dua tombol jepret sekaligus di `08_scan_struk.png` dan 4 baris chip preset bertumpuk di `10_penjualan_cepat.png`.
   - Ketidaksesuaian identitas `@warungkopisenja` vs `Kedai Minuman Said` di `24_profil.png`.
6. **Tombol & Ilustrasi Datar Tanpa Karakter (*Stock Material Look*)**
   - *Bukti:* Avatar kotak biru tua di `06_beranda.png`, ikon robot standar di `23_chat_ai.png`, ikon lingkaran kosong di `02_onboarding.png` dan *empty states*, tombol primer kuning solid tanpa gradasi/cahaya tepi atas.
   - *Alasan:* Aplikasi UMKM yang berkelas harus terasa hangat dan "dibuat dengan tangan" (*crafted*), bukan ikon default yang ditempel di atas persegi bulat.

---

## 4. Usulan Satu Arah Penyempurnaan: **"Buku Kas Daun & Emas" (*Warm Botanical Ledger*)**

> [!NOTE]
> Arah ini digantikan oleh [docs/brainstorming_poles.md](file:///d:/BussnApp/docs/brainstorming_poles.md) (pengguna memilih tetap memakai palet dasar acuan).

Arah desain tunggal ini **tetap setia 100% pada kehangatan kertas krem & emas matahari dari 8 gambar acuan**, sekaligus menyatukannya secara harmonis dengan mandat `TASK_6.md` (*gradasi dari keluarga hijau brand dengan aksen hangat di area penting, komposisi variatif tanpa sup kartu, gerak hidup*).

> **Filosofi Inti:** Bayangkan buku kas UMKM modern yang berkelas — halaman kertas krem yang bersih & lega, dibingkai sampul **hijau daun brand** hanya di momen-momen kunci kesiapan bisnis, disinari aksen **emas matahari** di setiap tindakan utama (*CTA*), dengan kolom angka keuangan sejajar presisi dan gerak responsif yang terasa ringan seperti kertas asli.

### 4.1 Elemen Khas (*Signature Craft Elements*)
1. **Pita Header Hijau Daun-Emas yang Menyusut (*Collapsing Botanical Hero*)**
   - Dipakai selektif hanya pada **Header Skor Beranda**, **Header Diagnosis**, dan **Momen Pembuka Splash/Onboarding**.
   - Saat digulir ke bawah, header besar menyusut mulus (*SliverAppBar* / scroll-linked interpolation) menjadi bar judul ringkas lengkap dengan lencana skor mini agar konteks skor selalu terjaga tanpa menyita layar.
2. **Tata Bahasa Komposisi 4-Pola (Bukan Semuanya Kartu Seragam)**
   - **Pola A — *Hero Band*:** Panel bergradasi hijau daun / krem-emas dengan elevasi lembut untuk **1 fokus utama layar** (Skor di Beranda & Diagnosis, Total Laba di Laporan, Nominal Besar di Penjualan Cepat).
   - **Pola B — *Hairline Ledger Sheet* (Buku Besar Garis Tipis):** Daftar Transaksi, rincian Laba Rugi / Arus Kas / Neraca, Pratinjau CSV, dan Daftar Pengaturan Profil disusun di atas satu bidang permukaan bersih `#FFFFFF` / `#FFFDF7` dengan pemisah garis tipis `1 dp` `#ECE3CE` dan kolom nominal kanan sejajar `tabularFigures()` — rapi, lapang, dan profesional.
   - **Pola C — *Tinted Editorial Strip*:** Metrik sekunder & 4 aspek kesiapan memakai permukaan warna lembut tanpa border tebal (`#FFF6DC`, `#E7F6EC`) sehingga ringan dipandang.
   - **Pola D — *Disciplined OrganicAmberCard*:** Hanya boleh muncul **maksimal 1 kartu sorotan utama per layar** (Kartu Profil Usaha di `201715`, 1 Masalah Prioritas #1 di Diagnosis, 1 Aksi Utama di Action Plan, 1 Ringkasan Stok Kritis di Stok) — mengembalikan wibawa visualnya!
3. **Pemisahan Bersih Kontrol Demo vs Konten Utama**
   - Baris chip `Isi | Hari ke-1 | Memuat | Galeri` dan `Normal | Galat | Terkunci` tidak lagi diletakkan sebagai deretan chip gemuk yang memotong hero di atas layar; diringkas menjadi **pill skenario/mode mungil di sudut AppBar atau bottom sheet ganti mode** (dengan tetap mempertahankan seluruh mekanisme dan label yang dibutuhkan pengujian Task 5).
4. **Identitas Kertas Struk Thermal Asli di Alur OCR**
   - Pratinjau struk di Scan Struk & Konfirmasi Struk diberi tepi bergerigi (*custom notched receipt edge*), garis putus-putus thermal, dan tipografi rapi sehingga alur scan terasa nyata & tak terlupakan.

### 4.2 Palet Gradasi & Warna Terverifikasi Kontras (Hex + WCAG 2.1)

Seluruh pasangan teks di atas gradasi telah dihitung rasio kontrasnya secara matematis (target minimum `4,5:1`, mayoritas tembus `> 6,0:1`):

| Peran & Area Pemakaian | Gradasi / Hex | Warna Teks di Atasnya | Rasio Kontras Terukur | Aturan Pemakaian |
|---|---|---|---|---|
| **Gradasi Hijau Brand (Fokus Skor & Onboarding)** | `#154D31` → `#1E6B43` → `#267D4F` (diagonal `topLeft → bottomRight`, kilau halus `#FFE093` @ 12% di sudut kanan-atas) | `#FFFFFF` (utama) · `#FFF6D6` (subjudul) · `#FFE093` (aksen kecil) | **9,82:1** / **6,48:1** / **5,09:1** (`#FFF`); **9,08:1**–**5,99:1** (`#FFF6D6`) | **Hanya di 3 area penting:** (1) Hero Skor Beranda & Diagnosis, (2) Splash & Header Onboarding, (3) Header Laba Positif / Pencapaian Selesai. |
| **Gradasi Emas Matahari (Tombol Utama / CTA)** | `#FAD25A` → `#F5C242` → `#E5A520` (vertikal halus + *top inner highlight* `#FFF3C4` @ 50%) | `#1F2430` (SemiBold/Bold) | **10,66:1** / **9,37:1** / **7,19:1** | Seluruh tombol utama (`BussnButton` primer), busur skor Cukup Siap, tombol aksi utama Catat & Simpan. |
| **Gradasi Krem Kertas (Kanvas & AI Consultant)** | `#FFFDF7` → `#F8F0DC` (lembut vertikal, tanpa blob acak) | `#1F2430` (utama) · `#565B66` (sekunder) | **15,26:1** / **6,69:1** | Latar kanvas utama, layar Konsultasi AI (`201445`), dan latar hero sekunder. |
| **Permukaan Ledger Bersih** | `#FFFFFF` dengan garis tipis `#ECE3CE` | `#1F2430` · `#565B66` | **15,5:1** / **6,80:1** | Buku besar Transaksi, tabel Laporan, Pratinjau PDF, Pengaturan Profil. |
| **Permukaan Hangat Sekunder** | `#F7F3EA` · Nav `#F1E7D1` · Input `#F3E8CD` | `#1F2430` · `#565B66` | **14,01:1** / **6,15:1** | Kartu sekunder, input formulir, bilah navigasi bawah. |
| **Sorotan Terbatas (`OrganicAmberCard`)** | `#FFB83D` → `#F59B1A` (hanya maks 1 per layar) | `#1F2430` | **9,1:1**–**8,2:1** | 1 kartu profil utama, 1 prioritas utama Action Plan/Masalah. |
| **Lencana Semantik (Tinted Pill)** | Hijau `#E7F6EC` / teks `#175A36` · Amber `#FFF4D2` / teks `#9A5B00` · Merah `#FEE8E6` / teks `#B91C1C` | Sesuai kolom kiri | **7,36:1** · **4,94:1** · **5,51:1** | Status skor (`Baik`, `Cukup Siap`), stok tipis, label OCR (`YellowField` tetap `#FFF3C4` + border `#F0B429`). |

**Kepatuhan Larangan Mutlak:**
- **0%** gradien ungu-biru.
- **0%** blob acak `BussnWarmCanvas` yang berulang.
- **0%** efek kaca (*glassmorphism*) berlebihan.
- **0%** ikon emoji.
- **0%** animasi berulang tanpa fungsi (selain indikator aktif seperti garis pindai kamera & titik mengetik chat yang juga menghormati `disableAnimations`).

### 4.3 Gaya Ilustrasi (*Warm Ink & Botanical Gold*)
Mengangkat gaya ilustrasi 4 aspek di `201637.png` & robot AI di `201445.png` menjadi sistem ilustrasi vektor `CustomPainter` yang seragam di seluruh aplikasi:
- **Ciri khas:** Garis tinta `#1F2430` ketebalan `2 dp` berujung bulat (`StrokeCap.round`), isi blok datar hangat (`#FFE093`, `#F5C242`, `#5FC95D`, `#FFFFFF`), dan detail 3 garis percikan (*sparkle ticks*) mikro yang konsisten dengan ikon acuan `201637.png`.
- **Penerapan spesifik:**
  1. **Maskot Robot Konsultasi AI** (`23_chat_ai.png`) — robot ramah berwajah gelap dengan mata emas menyala di lingkaran matahari `#F5C242`, persis roh `201445.png`.
  2. **Avatar Pemilik Usaha** (`06_beranda.png`, `24_profil.png`) — ilustrasi monokrom-hangat / monogram berbingkai lingkaran emas-hijau, menggantikan kotak biru tua yang kaku.
  3. **Ilustrasi 3 Layar Onboarding & 4 Keadaan Kosong** — buku kas bersinar, kamera struk dengan kilau emas, grafik bertumbuh dengan daun hijau, dan kotak stok rapi — bukan sekadar satu ikon Material standar dalam lingkaran krem.
  4. **Motif Kelopak Botani Terukur** — hanya di sudut header Login/Daftar (mengikuti `195143.png`) dan sudut halus header hijau-emas, bukan blob abstrak di semua halaman.

### 4.4 Konsep Gerak (*Tactile Ledger Motion*)
Semua animasi tunduk penuh pada `MediaQuery.disableAnimationsOf(context)` (saat *Reduce Motion* aktif, durasi langsung `0 ms` & transisi instan tanpa kedip), dan menjaga target **60 fps** (hanya menganimasikan `transform`, `opacity`, dan `CustomPainter` ringan):
1. **Transisi `Hero` Lintas Layar:**
   - Cincin `ScoreGauge` dari Beranda meluncur & membesar mulus ke Diagnosis (`heroTag: 'bussn-score-gauge'`).
   - Pratinjau kertas struk dari Scan Struk meluncur ke Konfirmasi Struk (`heroTag: 'bussn-receipt-preview'`).
   - Kartu produk di Katalog meluncur ke header Form Produk (`heroTag: 'bussn-product-<id>'`).
2. **Header Menyusut Saat Digulir (*Scroll-Driven Collapse*):**
   - Beranda, Diagnosis, Laporan, dan Profil menggunakan `CustomScrollView` + `SliverAppBar` kustom (atau *pinned collapsing header*) sehingga saat digulir ke bawah, pita hero menyusut halus menjadi ringkasan satu baris yang menempel rapi di atas.
3. **Meteran Skor & Grafik Hidup:**
   - `ScoreGauge`: busur menyapu (*sweep*) bergradasi halus dengan ujung bercahaya + angka tabular menghitung naik (`700 ms`, `easeOutCubic`), disertai *pulse* sekali (tidak berulang) saat angka mencapai target.
   - `TrendChartPreview` (Laporan): garis tren menggambar kiri-ke-kanan (*path reveal* `550 ms`) dan merespons sentuhan tooltip secara instan tanpa jank.
4. **Respons Sentuh Taktil & Perayaan Singkat:**
   - Setiap tombol & baris aksi punya respons tekan skala `0,97` (`100 ms`), bayangan turun menipis, dan `HapticFeedback.lightImpact()`.
   - Saat simpan transaksi/struk berhasil atau menyelesaikan tugas Action Plan: perayaan singkat `650 ms` berupa lingkaran centang mekar + 6 partikel percikan emas-hijau (langsung berhenti setelah 1 putaran, tidak mengulang tanpa henti).
5. **Keadaan Memuat & Kosong yang Dirancang Serius:**
   - *Skeleton shimmer* bernuansa krem-emas hangat yang mengikuti bentuk layout baru (pita hero + baris ledger), bukan deretan balok abu-abu generik.

---

## 5. Rencana Urutan Pengerjaan Tahap B (Menunggu Persetujuan)

Jika arah **"Buku Kas Daun & Emas"** di atas disetujui, Tahap B akan dikerjakan secara berurutan tanpa mengubah alur maupun logika repository dari Task 5:

1. **Token & Komponen Dasar (`lib/theme/`, `lib/widgets/`):**
   - Perbarui `tokens.dart` & `motion.dart` (palet gradasi hijau daun & emas matahari, token bayangan hangat, durasi & helper `Hero`/celebration).
   - Poles `BussnButton` (gradasi emas taktil + top rim highlight), `ScoreGauge` (sweep gradient + Hero), `ConfidenceBadge` (perbaiki bug duplikat `"Sedang: Sedang:"`), `IndicatorBar` (hilangkan border ganda saat di-expand), `BussnBackground` (hapus blob acak, ganti motif kelopak botani terukur), buat komponen *Hairline Ledger*, ilustrasi vektor kustom, dan *CelebrationBurst* 1-shot.
2. **Beranda (`home_screen.dart`):**
   - Header sapaan & Hero Skor hijau-emas yang menyusut saat digulir, `Hero` score ring ke Diagnosis, rapikan pintasan cepat agar tampil utuh *above the fold*, perbaiki avatar, desain ulang keadaan Hari Pertama & Memuat, rapikan kontrol ganti skenario tanpa memotong hero.
3. **Splash, Onboarding, Auth & Setup (`splash`, `onboarding`, `login`, `register`, `setup`):**
   - Momen pembuka gradasi hijau daun-emas, ilustrasi khusus 3 layar onboarding, bersihkan chip QA dari atas form Login agar setia ke `195143.png`, tingkatkan bentuk kartu kategori 5-pilihan di Setup agar lebih dekat ke `201602.png`.
4. **Alur Catat & Struk (`catat_sheet`, `scan_struk`, `konfirmasi_struk`, `penjualan_cepat`, `pengeluaran`, `rekap_harian`, `impor_csv`):**
   - Perbaiki viewfinder kamera & hilangkan shutter ganda, kertas struk bergerigi + `Hero` ke Konfirmasi Struk, rapikan pemicu uji struk dobel, ubah 4 preset Penjualan Cepat jadi 1 strip horizontal di atas keypad besar, pakai *hairline ledger* untuk Impor CSV & Rekap, tambahkan perayaan singkat saat simpan.
5. **Diagnosis, Action Plan & Growth (`diagnosis`, `action_plan`, `growth`):**
   - Collapsing hero skor + penerima `Hero` dari Beranda, hilangkan border ganda pada 7 Indikator, batasi `OrganicAmberCard` hanya pada kartu Prioritas #1, ubah Growth 3 tahap menjadi *milestone stepper* visual yang hidup.
6. **Laporan & Pratinjau PDF (`laporan`, `laporan_pdf`):**
   - Padatkan 3 baris chip menjadi 1 *segmented tab* + pemilih periode ringkas (membebaskan 25%+ ruang atas), tampilkan angka Laba Rugi / Arus Kas / Neraca dalam format *ledger sheet* bersih + animasi garis grafik tren, poles pratinjau PDF seperti lembar laporan resmi.
7. **Transaksi, Katalog, Stok, Chat AI, Profil & Galeri:**
   - Perbaiki penyejajaran kolom Rupiah Daftar Transaksi (`Row` kanan sejajar, anti turun baris), hilangkan tombol Stok ganda di Katalog + `Hero` ke Form Produk, ganti 3 kartu oranye Stok dengan 1 ringkasan kritis + daftar baris stok dengan bar level, hadirkan maskot robot vektor di Konsultasi AI, perbaiki handle `@kedaiminumansaid` & grup pengaturan rapi di Profil.
8. **Verifikasi Akhir (`PERIKSA`):**
   - Ambil ulang 24 screenshot ke `docs/screenshots/sesudah/` untuk perbandingan sebelum vs sesudah.
   - Uji kontras ≥ 4,5:1, skala teks 130%, *Reduce Motion*, `flutter analyze`, seluruh test Task 5 (`widget_test`, `demo_logic_test`, `integration_test`), serta cek kelancaran di `flutter run --profile`.
