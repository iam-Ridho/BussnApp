import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bussnapp/data/dummy.dart';
import 'package:bussnapp/main.dart';
import 'package:bussnapp/router.dart';
import 'package:bussnapp/widgets/bussn_bottom_nav.dart';
import 'package:bussnapp/widgets/disclaimer_banner.dart';
import 'package:bussnapp/widgets/score_gauge.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'Task 1: /galeri lengkap dan aman di layar kecil 320dp skala 130%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/galeri',
        splashAutoNavigate: false,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Galeri Komponen'), findsOneWidget);
      expect(find.byType(BussnBottomNav), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Aktif: langsung ke keadaan akhir'), findsOneWidget);

      final scrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;

      await tester.scrollUntilVisible(
        find.byType(ScoreGauge),
        250,
        scrollable: scrollable,
        maxScrolls: 10,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ScoreGauge), findsOneWidget);
    },
  );

  testWidgets(
    'Task 2: Alur Splash -> Onboarding -> Login/Daftar -> Setup -> Beranda '
    '(skor count-up, 320dp, keyboard terbuka, skala 130%)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/splash',
        splashAutoNavigate: false,
      );

      Future<void> pumpWithMetrics({double keyboardInset = 0}) async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(320, 640),
              textScaler: const TextScaler.linear(1.3),
              viewInsets: EdgeInsets.only(bottom: keyboardInset),
            ),
            child: BussnApp(router: router),
          ),
        );
      }

      // 1. Splash
      await pumpWithMetrics();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('BussnApp'), findsOneWidget);
      await tester.tap(find.text('Mulai'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 2. Onboarding 3 layar + tombol Lewati ada di tiap layar
      expect(find.text('Lewati'), findsOneWidget);
      expect(find.text('Catat keuangan usahamu tanpa ribet'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Lewati'), findsOneWidget);
      expect(
        find.text('Lihat skor kesiapan usaha secara transparan'),
        findsOneWidget,
      );
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Lewati'), findsOneWidget);
      expect(find.text('Mulai sekarang'), findsOneWidget);
      await tester.tap(find.text('Mulai sekarang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 3. Login: cek Normal, Galat, Terkunci, dan keyboard terbuka
      expect(find.text('Selamat datang'), findsOneWidget);
      await pumpWithMetrics(keyboardInset: 240);
      await tester.pump(const Duration(milliseconds: 200));
      await pumpWithMetrics(keyboardInset: 0);
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Galat'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Email atau kata sandi tidak sesuai'), findsOneWidget);
      expect(find.text('Coba masuk lagi'), findsOneWidget);

      await tester.tap(find.text('Terkunci'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Akun terkunci sementara'), findsOneWidget);
      expect(find.text('Terlalu banyak percobaan'), findsOneWidget);

      // Buka layar Daftar (2 persetujuan terpisah + keyboard terbuka)
      await tester.scrollUntilVisible(
        find.text('Daftar'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Daftar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Buat akun baru'), findsOneWidget);
      await pumpWithMetrics(keyboardInset: 240);
      await tester.pump(const Duration(milliseconds: 200));
      await pumpWithMetrics(keyboardInset: 0);
      await tester.pump(const Duration(milliseconds: 200));

      final regScroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Pemrosesan data keuangan usaha'),
        240,
        scrollable: regScroll,
      );
      expect(find.text('Pemrosesan data keuangan usaha'), findsOneWidget);
      expect(find.text('Ringkasan data untuk saran AI'), findsOneWidget);

      // Centang Persetujuan 1 (Wajib) lalu lanjut Daftar sekarang
      await tester.tap(find.text('Pemrosesan data keuangan usaha'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.scrollUntilVisible(
        find.text('Daftar sekarang'),
        240,
        scrollable: regScroll,
      );
      await tester.tap(find.text('Daftar sekarang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 4. Setup 5 langkah bertahap dengan progres 1/5 -> 5/5
      expect(find.text('Kenali bisnis kamu'), findsOneWidget);
      expect(find.text('1/5'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Sudah Berapa Lama Berjalan?'), findsOneWidget);
      expect(find.text('2/5'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Lengkapi profil usahamu'), findsOneWidget);
      expect(find.text('3/5'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Catat kas & modal awal'), findsOneWidget);
      expect(find.text('4/5'), findsOneWidget);
      // Uji keyboard terbuka saat input MoneyField
      await pumpWithMetrics(keyboardInset: 240);
      await tester.pump(const Duration(milliseconds: 200));
      await pumpWithMetrics(keyboardInset: 0);
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Utang usaha & stok awal'), findsOneWidget);
      expect(find.text('5/5'), findsOneWidget);
      // Uji matikan "Tidak ada utang usaha" agar kolom pemberi, sisa, & cicilan tampil rapi
      await tester.ensureVisible(find.text('Tidak ada utang usaha'));
      await tester.tap(find.text('Tidak ada utang usaha'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Pemberi utang'), findsOneWidget);
      expect(find.text('Sisa utang usaha'), findsOneWidget);
      expect(find.text('Cicilan per bulan'), findsOneWidget);
      await pumpWithMetrics(keyboardInset: 240);
      await tester.pump(const Duration(milliseconds: 200));
      await pumpWithMetrics(keyboardInset: 0);
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Buka Beranda'));

      // 5. Beranda pertama dibuka: pastikan skor menghitung naik (belum 72% pada t=120ms, lalu 72% setelah selesai)
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Halo Said!'), findsOneWidget);
      expect(find.text('72%'), findsNothing);

      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('72%'), findsOneWidget);

      // Gulir Beranda Isi untuk cek DisclaimerBanner & 3 Masalah Teratas (0 overflow)
      final homeScroll = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byType(DisclaimerBanner),
        240,
        scrollable: homeScroll,
        maxScrolls: 10,
      );
      expect(find.byType(DisclaimerBanner), findsOneWidget);
      expect(find.text(BussnDummy.disclaimerText), findsOneWidget);

      // Pastikan bebas kata terlarang
      for (final forbidden in [
        'layak kredit',
        'pasti disetujui',
        'jaminan pinjaman',
      ]) {
        expect(find.textContaining(forbidden), findsNothing);
      }

      await tester.scrollUntilVisible(
        find.text('3 Masalah teratas'),
        300,
        scrollable: homeScroll,
        maxScrolls: 12,
      );
      expect(find.text('3 Masalah teratas'), findsOneWidget);

      // Kembali ke atas, uji mode Hari ke-1 (kosong) dan Memuat
      await tester.scrollUntilVisible(
        find.text('Hari ke-1'),
        -350,
        scrollable: homeScroll,
        maxScrolls: 12,
      );
      await tester.tap(find.text('Hari ke-1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.text('Seberapa siap bisnismu untuk berkembang?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Memuat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.bySemanticsLabel('Sedang memuat data'), findsWidgets);
    },
  );

  testWidgets('Task 2: Tombol Lewati di Onboarding langsung menuju Login', (
    WidgetTester tester,
  ) async {
    final router = createBussnRouter(
      initialLocation: '/onboarding',
      splashAutoNavigate: false,
    );
    await tester.pumpWidget(BussnApp(router: router));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Lewati'), findsOneWidget);
    await tester.tap(find.text('Lewati'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Selamat datang'), findsOneWidget);
  });

  testWidgets(
    'Task 3A: Sheet Catat -> Scan Struk -> Konfirmasi (2 perlu dicek, struk dobel, berhasil simpan) '
    '-> Penjualan Cepat keypad -> Pengeluaran 10 kategori -> Rekap Harian (320dp, 130%)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/beranda',
        splashAutoNavigate: false,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));

      // 1. Sheet Catat -> Foto Struk Belanja
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Foto Struk Belanja'), findsOneWidget);
      expect(find.text('Penjualan Cepat'), findsOneWidget);
      expect(find.text('Pengeluaran Manual'), findsOneWidget);
      expect(find.text('Rekap Harian'), findsOneWidget);
      expect(find.text('Impor Mutasi CSV'), findsOneWidget);

      await tester.tap(find.text('Foto Struk Belanja'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 2. Kamera tiruan -> Ambil Foto & Pindai Struk
      expect(find.text('Ambil Foto & Pindai Struk'), findsOneWidget);
      await tester.tap(find.text('Ambil Foto & Pindai Struk'));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 350));

      // 3. Konfirmasi Struk: cek tombol Simpan (2 perlu dicek) -> klik Sudah benar -> Dialog Struk Dobel -> Berhasil Simpan
      expect(find.text('Simpan (2 perlu dicek)'), findsOneWidget);

      final confirmScroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Sudah benar').first,
        220,
        scrollable: confirmScroll,
      );
      await tester.tap(find.text('Sudah benar').first);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Simpan (1 perlu dicek)'), findsOneWidget);

      // Uji dialog struk dobel (Batalkan default, lalu Tetap simpan)
      await tester.tap(find.text('Coba dialog struk dobel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Struk ini mirip catatan lama'), findsOneWidget);
      await tester.ensureVisible(find.text('Batalkan'));
      expect(find.text('Batalkan'), findsOneWidget);
      await tester.ensureVisible(find.text('Tetap simpan'));
      await tester.tap(find.text('Tetap simpan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.text('Struk tersimpan rapi ke catatan usahamu'),
        findsOneWidget,
      );

      // 4. Penjualan Cepat dengan keypad besar
      router.go('/catat/penjualan');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Penjualan Cepat'), findsOneWidget);
      final saleScroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('5'),
        220,
        scrollable: saleScroll,
      );
      await tester.tap(find.text('5'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Rp250.005'), findsOneWidget);

      // 5. Pengeluaran Manual 10 kategori (cek juga keyboard terbuka)
      router.go('/catat/pengeluaran');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Pilih kategori (10 kategori)'), findsOneWidget);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
            viewInsets: EdgeInsets.only(bottom: 240),
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Simpan Pengeluaran'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Pengeluaran Tersimpan'), findsOneWidget);

      // 6. Rekap Harian
      router.go('/catat/rekap');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Rekap Harian'), findsOneWidget);
      await tester.tap(find.text('Simpan Rekap Harian'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Rekap Tersimpan'), findsOneWidget);
    },
  );

  testWidgets(
    'Task 3B: Daftar Transaksi (filter, geser hapus, tag massal, kosong) -> '
    'Impor CSV (pratinjau, galat, kosong) -> Katalog & Form Resep -> Stok tipis '
    '(320dp, keyboard terbuka, skala 130%)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/transaksi',
        splashAutoNavigate: false,
      );

      Future<void> pumpMetrics({double keyboard = 0}) async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(320, 640),
              textScaler: const TextScaler.linear(1.3),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: BussnApp(router: router),
          ),
        );
      }

      // 1. Daftar Transaksi: filter, geser hapus, tag massal, kosong
      await pumpMetrics();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Daftar Transaksi'), findsOneWidget);
      expect(find.text('Toko Bahan Jaya Samarinda'), findsOneWidget);

      // Geser ke kiri untuk hapus transaksi pertama
      await tester.drag(
        find.text('Toko Bahan Jaya Samarinda'),
        const Offset(-300, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Urungkan'), findsOneWidget);

      // Mode Tag Massal -> Pilih semua belum ditag -> Tandai Usaha
      await tester.tap(find.textContaining('Tag massal'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Pilih semua belum ditag'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Tandai Usaha'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('Tag massal (0 belum ditag)'), findsOneWidget);

      // Keadaan kosong
      await tester.tap(find.text('Cek kosong'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Belum ada transaksi di sini'), findsOneWidget);

      // 2. Pratinjau Impor CSV (normal, galat format, kosong, impor -> tag massal)
      router.go('/catat/csv');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Impor Mutasi CSV'), findsOneWidget);
      expect(find.text('3 Belum tercatat'), findsOneWidget);

      await tester.tap(find.text('Galat format'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Format CSV belum sesuai'), findsOneWidget);

      await tester.tap(find.text('Kosong'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Belum ada file mutasi dipilih'), findsOneWidget);

      await tester.tap(find.text('Pratinjau CSV'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Impor 3 baris belum tercatat'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('3 baris mutasi masuk!'), findsOneWidget);

      // 3. Katalog -> Margin tipis -> Kosong -> Form Produk & Resep (keyboard terbuka)
      router.go('/katalog');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Katalog & Resep'), findsOneWidget);
      expect(find.text('Es Kopi Susu Gula Aren'), findsOneWidget);

      await tester.tap(find.text('Margin tipis'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Matcha Latte Creamy'), findsOneWidget);

      await tester.tap(find.text('Cek kosong'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Belum ada produk di katalog'), findsOneWidget);

      // Buka Form Produk & Resep + uji keyboard terbuka
      await tester.tap(find.text('Tambah Produk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Form Produk & Resep'), findsOneWidget);
      await pumpMetrics(keyboard: 240);
      await tester.pump(const Duration(milliseconds: 200));
      await pumpMetrics(keyboard: 0);
      await tester.pump(const Duration(milliseconds: 200));

      final formScroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Tambah bahan'),
        220,
        scrollable: formScroll,
      );
      await tester.tap(find.text('Tambah bahan'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Resep bahan baku (1)'), findsOneWidget);

      // 4. Daftar Stok dengan penanda tipis & keadaan kosong
      router.go('/stok');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Stok Bahan Baku'), findsOneWidget);
      expect(find.text('Susu UHT Full Cream 1 L'), findsOneWidget);
      expect(find.text('Stok tipis'), findsWidgets);

      await tester.tap(find.text('Cek kosong'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Belum ada stok bahan tercatat'), findsOneWidget);

      // Pastikan bebas kata terlarang di layar akhir
      for (final forbidden in [
        'layak kredit',
        'pasti disetujui',
        'jaminan pinjaman',
      ]) {
        expect(find.textContaining(forbidden), findsNothing);
      }
    },
  );

  testWidgets(
    'Task 4A: Laporan (Laba Rugi, Arus Kas, Neraca, periode, memuat, kosong) '
    '-> Pratinjau PDF (disclaimer wajib) pada layar 320dp skala 130%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/laporan',
        splashAutoNavigate: false,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      // Laba Rugi (Des 2026)
      expect(find.text('Laporan Usaha'), findsOneWidget);
      expect(find.text('Rp4.820.000'), findsWidgets);

      // Ganti ke Arus Kas
      await tester.ensureVisible(find.text('Arus Kas'));
      await tester.tap(find.text('Arus Kas'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Rp3.950.000'), findsOneWidget);

      // Ganti ke Neraca
      await tester.ensureVisible(find.text('Neraca'));
      await tester.tap(find.text('Neraca'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Rp21.650.000'), findsWidgets);

      // Ganti periode ke Nov 2026
      await tester.ensureVisible(find.text('Nov 2026'));
      await tester.tap(find.text('Nov 2026'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Rp19.120.000'), findsWidgets);

      // Uji keadaan Memuat & Kosong
      await tester.tap(find.text('Memuat'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Kosong'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Belum ada laporan di periode ini'), findsOneWidget);

      // Kembali ke Isi & buka Pratinjau PDF
      await tester.tap(find.text('Isi'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('PDF'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Pratinjau PDF'), findsOneWidget);
      expect(find.text('Periode Nov 2026'), findsOneWidget);
      expect(find.text('Rp19.120.000'), findsWidgets);

      // Pastikan Disclaimer wajib tampil di Pratinjau PDF
      final pdfScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text(BussnDummy.disclaimerText),
        220,
        scrollable: pdfScroll,
      );
      expect(find.text(BussnDummy.disclaimerText), findsOneWidget);

      // Pastikan bebas kata terlarang
      for (final forbidden in [
        'layak kredit',
        'pasti disetujui',
        'jaminan pinjaman',
      ]) {
        expect(find.textContaining(forbidden), findsNothing);
      }
    },
  );

  testWidgets(
    'Task 4B: Diagnosis (skor, disclaimer, 7 indikator buka/tutup, BEP) '
    '-> Action Plan (5 kartu, tandai selesai) -> Growth (terkunci, terbuka, 3 tahap, disclaimer) '
    'pada layar 320dp skala 130%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/diagnosis',
        splashAutoNavigate: false,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));

      // Diagnosis: skor + disclaimer wajib + 7 indikator + titik impas
      expect(find.text('Diagnosis Usaha'), findsOneWidget);
      final diagScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text(BussnDummy.disclaimerText),
        200,
        scrollable: diagScroll,
      );
      expect(find.text(BussnDummy.disclaimerText), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('7. Kelengkapan Bukti & Struk'),
        240,
        scrollable: diagScroll,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(find.text('7. Kelengkapan Bukti & Struk'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('7. Kelengkapan Bukti & Struk'), findsOneWidget);
      await tester.tap(find.text('7. Kelengkapan Bukti & Struk'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('Rp5.200.000 / bulan'),
        240,
        scrollable: diagScroll,
      );
      expect(find.text('Rp5.200.000 / bulan'), findsOneWidget);

      // Action Plan: 5 kartu + toggle selesai
      router.go('/action-plan');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Action Plan'), findsOneWidget);
      expect(find.text('1 dari 5 selesai'), findsOneWidget);
      final actionScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Tandai selesai').first,
        200,
        scrollable: actionScroll,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Tandai selesai').first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('2 dari 5 selesai'),
        -240,
        scrollable: actionScroll,
      );
      expect(find.text('2 dari 5 selesai'), findsOneWidget);

      // Growth: terkunci -> terbuka -> pilih tujuan & modal -> 3 tahap + disclaimer
      router.go('/growth');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Growth Plan masih terkunci'), findsOneWidget);
      final growthScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text(BussnDummy.disclaimerText),
        240,
        scrollable: growthScroll,
      );
      expect(find.text(BussnDummy.disclaimerText), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Lihat Pratinjau Terbuka'),
        -240,
        scrollable: growthScroll,
      );
      await tester.tap(find.text('Lihat Pratinjau Terbuka'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.scrollUntilVisible(
        find.text('1. Pilih tujuan pertumbuhan'),
        -240,
        scrollable: growthScroll,
      );
      expect(find.text('1. Pilih tujuan pertumbuhan'), findsOneWidget);
      await tester.ensureVisible(find.text('Stok grosir'));
      await tester.pump();
      await tester.tap(find.text('Stok grosir'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(find.text('Rp10–20 jt'));
      await tester.pump();
      await tester.tap(find.text('Rp10–20 jt'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.scrollUntilVisible(
        find.text(BussnDummy.disclaimerText),
        240,
        scrollable: growthScroll,
      );
      expect(find.text(BussnDummy.disclaimerText), findsOneWidget);

      for (final forbidden in [
        'layak kredit',
        'pasti disetujui',
        'jaminan pinjaman',
      ]) {
        expect(find.textContaining(forbidden), findsNothing);
      }
    },
  );

  testWidgets(
    'Task 4C & Navigasi 5 menu: Chat AI (chip, gelembung, indikator mengetik) '
    '-> Profil (offline banner, izin AI, kurangi animasi, hapus akun dialog) '
    '-> navigasi penuh Beranda/Laporan/Diagnosis/Profil (320dp, 130%, disableAnimations)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createBussnRouter(
        initialLocation: '/chat',
        splashAutoNavigate: false,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: false,
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      // Chat AI: sambutan + chip pertanyaan -> indikator mengetik -> balasan AI
      expect(find.text('Konsultasi AI'), findsOneWidget);
      final chatScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Kenapa skorku belum naik?'),
        200,
        scrollable: chatScroll,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Kenapa skorku belum naik?'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.scrollUntilVisible(
        find.text('Mengetik...'),
        -200,
        scrollable: chatScroll,
      );
      expect(find.text('Mengetik...'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Buka Action Plan'), findsOneWidget);

      // Profil: offline banner, izin AI, kurangi animasi, hapus akun dialog
      router.go('/profil');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Profil'), findsWidgets);
      expect(find.text(BussnDummy.sampleBusinessName), findsOneWidget);

      await tester.tap(find.text('Cek offline'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Kamu sedang offline'), findsOneWidget);

      final profScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Izin Analisis AI'),
        240,
        scrollable: profScroll,
      );
      expect(find.text('Izin Analisis AI'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hapus Akun'),
        240,
        scrollable: profScroll,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(profScroll, const Offset(0, -140));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Hapus Akun'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Hapus akun ini?'), findsOneWidget);
      await tester.tap(find.text('Batalkan'));
      await tester.pump(const Duration(milliseconds: 200));

      // Uji navigasi penuh 5 menu & disableAnimations: true
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: BussnApp(router: router),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Beranda'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Halo Said!'), findsOneWidget);

      await tester.tap(find.text('Laporan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Laporan Usaha'), findsOneWidget);

      await tester.tap(find.text('Diagnosis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Diagnosis Usaha'), findsOneWidget);

      await tester.tap(find.text('Profil').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Profil'), findsWidgets);

      for (final forbidden in [
        'layak kredit',
        'pasti disetujui',
        'jaminan pinjaman',
      ]) {
        expect(find.textContaining(forbidden), findsNothing);
      }
    },
  );
}
