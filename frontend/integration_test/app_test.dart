import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/main.dart';
import 'package:bussnapp/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Integration test wajib TASK_5.md:
/// login -> scan struk (koreksi, simpan, stok bertambah) -> catat penjualan ->
/// lihat laporan diperbarui -> ubah status langkah di Action Plan -> cek izin AI & Mode demo di Profil.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Alur end-to-end beta/demo: Login -> Scan Struk & Stok -> Penjualan Cepat -> '
    'Laporan -> Action Plan -> Profil (Mode demo, Izin AI, 3 Skenario, Logout)',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = DemoLocalStore();
      await store.hydrate();

      final router = createBussnRouter(
        initialLocation: '/login',
        splashAutoNavigate: false,
      );

      await tester.pumpWidget(
        BussnApp(router: router, initialStore: store),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Login dengan akun demo -> langsung ke Beranda
      expect(find.text('Selamat datang'), findsOneWidget);
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Halo Said!'), findsOneWidget);

      // 2. Scan struk tiruan -> koreksi -> simpan -> stok bertambah
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Foto Struk Belanja'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.tap(find.text('Ambil Foto & Pindai Struk'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Simpan (2 perlu dicek)'), findsOneWidget);
      // Cek kedua kolom kuning
      final confirmScroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Sudah benar').first,
        200,
        scrollable: confirmScroll,
      );
      await tester.tap(find.text('Sudah benar').first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.scrollUntilVisible(
        find.text('Sudah benar').first,
        200,
        scrollable: confirmScroll,
      );
      await tester.tap(find.text('Sudah benar').first);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Simpan Struk'), findsOneWidget);
      await tester.tap(find.text('Simpan Struk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
      expect(
        find.textContaining('Stok otomatis bertambah'),
        findsOneWidget,
      );

      // 3. Catat penjualan cepat -> muncul di Beranda & Laporan
      router.go('/catat/penjualan');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final saleScroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Catat Rp25.000'),
        200,
        scrollable: saleScroll,
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Catat Rp25.000'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.text('Penjualan Tersimpan'), findsOneWidget);

      // 4. Lihat Laporan & pastikan angka terbarui dari transaksi baru
      router.go('/laporan');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Laporan Usaha'), findsOneWidget);
      expect(find.textContaining('Diperbarui otomatis'), findsOneWidget);

      // 5. Buka Diagnosis -> Action Plan -> ubah status langkah
      await tester.tap(find.text('Diagnosis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Diagnosis Usaha'), findsOneWidget);
      final diagScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Tanya Konsultasi AI'),
        200,
        scrollable: diagScroll,
      );
      expect(find.text('Tanya Konsultasi AI'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Action Plan'),
        -200,
        scrollable: diagScroll,
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Action Plan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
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
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Tandai selesai').first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('2 dari 5 selesai'),
        -220,
        scrollable: actionScroll,
      );
      expect(find.text('2 dari 5 selesai'), findsOneWidget);

      // 6. Profil: cek label Mode demo, matikan Izin AI -> fitur AI sembunyi, & Logout
      router.go('/profil');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Mode demo'), findsOneWidget);

      final profScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Skenario Skor Demo'),
        220,
        scrollable: profScroll,
      );
      expect(find.text('Skenario Skor Demo'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Izin Analisis AI'),
        220,
        scrollable: profScroll,
      );
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Izin Analisis AI'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Konsultasi AI'), findsNothing);

      // Pastikan di Diagnosis tombol AI juga disembunyikan
      await tester.tap(find.text('Diagnosis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Tanya Konsultasi AI'), findsNothing);

      // Kembali ke Profil -> Keluar dari Akun
      await tester.tap(find.text('Profil'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final profScroll2 = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Keluar dari Akun'),
        260,
        scrollable: profScroll2,
      );
      await tester.drag(profScroll2, const Offset(0, -140));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Keluar dari Akun'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Selamat datang'), findsOneWidget);
    },
  );
}
