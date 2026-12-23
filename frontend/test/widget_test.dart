import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:bussnapp/data/dummy.dart';
import 'package:bussnapp/main.dart';
import 'package:bussnapp/router.dart';
import 'package:bussnapp/widgets/bussn_bottom_nav.dart';
import 'package:bussnapp/widgets/disclaimer_banner.dart';
import 'package:bussnapp/widgets/score_gauge.dart';

void main() {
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
}
