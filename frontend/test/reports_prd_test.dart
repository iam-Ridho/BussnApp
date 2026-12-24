import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/data/demo/demo_repositories.dart';
import 'package:bussnapp/data/dummy.dart';
import 'package:bussnapp/main.dart';
import 'package:bussnapp/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('PRD D-01 s.d. D-04: Laporan Keuangan & Grafik Tren', () {
    test('formatRunwayLabel menampilkan 1 desimal bulan atau "tak terhingga"', () {
      expect(formatRunwayLabel(2.24, hasExpense: true), '2,2 bulan');
      expect(formatRunwayLabel(0.5, hasExpense: true), '0,5 bulan');
      expect(formatRunwayLabel(10.0, hasExpense: false), 'tak terhingga');
      expect(formatRunwayLabel(null, hasExpense: true), 'tak terhingga');
      expect(
        formatRunwayLabel(double.infinity, hasExpense: true),
        'tak terhingga',
      );
    });

    test('reportGranularityForDays mengelompokkan Harian / Mingguan / Bulanan',
        () {
      expect(reportGranularityForDays(7), 'Harian');
      expect(reportGranularityForDays(90), 'Harian');
      expect(reportGranularityForDays(120), 'Mingguan');
      expect(reportGranularityForDays(180), 'Mingguan');
      expect(reportGranularityForDays(365), 'Bulanan');
    });

    test(
      'DemoReportRepository menyediakan periode 7h/30h/3bln/6bln/1thn & rentang bebas',
      () async {
        final store = DemoLocalStore();
        await store.hydrate();
        final repo = DemoReportRepository(store);

        final periods = await repo.getAllPeriods();
        final ids = periods.map((p) => p.id).toSet();
        expect(
          ids,
          containsAll([
            'des2026',
            'nov2026',
            'okt2026',
            '7hari',
            '30hari',
            '3bulan',
            '6bulan',
            '1tahun',
          ]),
        );

        final p6 = await repo.getReport('6bulan');
        expect(p6.granularityLabel, 'Mingguan');
        expect(p6.hppMethodLabel, 'estimasi dari pembelian bahan');

        final p1y = await repo.getReport('1tahun');
        expect(p1y.granularityLabel, 'Bulanan');

        // Rentang bebas: 14 hari -> Harian, 150 hari -> Mingguan, 300 hari -> Bulanan
        final customShort = await repo.getCustomRangeReport(
          DateTime(2026, 12, 11),
          DateTime(2026, 12, 24),
        );
        expect(customShort.id, 'custom');
        expect(customShort.granularityLabel, 'Harian');
        expect(customShort.dateRange, contains('14 hari'));

        final customMid = await repo.getCustomRangeReport(
          DateTime(2026, 7, 1),
          DateTime(2026, 11, 28),
        );
        expect(customMid.granularityLabel, 'Mingguan');

        final customLong = await repo.getCustomRangeReport(
          DateTime(2026, 1, 1),
          DateTime(2026, 12, 24),
        );
        expect(customLong.granularityLabel, 'Bulanan');
      },
    );

    testWidgets(
      'ReportsScreen menampilkan Metode HPP, Margin, Runway, seri tren, & periode lengkap (320dp, 130%)',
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

        // 1. Laba Rugi: Margin Kotor, Margin Bersih, Metode HPP
        final scroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;

        await tester.scrollUntilVisible(
          find.text('Metode HPP: dari katalog'),
          180,
          scrollable: scroll,
        );
        expect(find.text('Margin Kotor'), findsOneWidget);
        expect(find.text('Margin Bersih'), findsOneWidget);
        expect(find.text('Metode HPP: dari katalog'), findsOneWidget);

        // 2. Toggle seri grafik: Omzet -> Pengeluaran -> Margin
        Future<void> centerAndTap(Finder target) async {
          if (tester.any(target)) {
            await Scrollable.ensureVisible(
              tester.element(target),
              alignment: 0.5,
            );
            await tester.pump(const Duration(milliseconds: 150));
          }
          await tester.tap(target);
          await tester.pump(const Duration(milliseconds: 350));
        }

        await tester.scrollUntilVisible(
          find.text('Pengeluaran'),
          140,
          scrollable: scroll,
        );
        await centerAndTap(find.text('Pengeluaran'));
        expect(find.text('Tren Pengeluaran (Des 2026)'), findsOneWidget);

        await centerAndTap(find.text('Margin'));
        expect(find.text('Tren Margin Bersih (Des 2026)'), findsOneWidget);

        // 3. Kembali ke atas -> ganti ke tab Arus Kas -> cek Daya Tahan Kas (Runway)
        await tester.scrollUntilVisible(
          find.text('Laba Rugi'),
          -240,
          scrollable: scroll,
        );
        await centerAndTap(find.text('Arus Kas'));
        await tester.scrollUntilVisible(
          find.text('Daya Tahan Kas (Runway)'),
          180,
          scrollable: scroll,
        );
        expect(find.text('Daya Tahan Kas (Runway)'), findsOneWidget);
        expect(find.text('2,2 bulan'), findsOneWidget);

        // 4. Kembali ke atas -> pilih periode 6 Bulan -> cek metode HPP estimasi & Rentang bebas
        await tester.scrollUntilVisible(
          find.text('Laba Rugi'),
          -240,
          scrollable: scroll,
        );
        await Scrollable.ensureVisible(
          tester.element(find.text('Rentang bebas')),
          alignment: 0.5,
        );
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text('Rentang bebas'), findsOneWidget);
        await centerAndTap(find.text('6 Bulan'));
        await centerAndTap(find.text('Laba Rugi'));

        await tester.scrollUntilVisible(
          find.text('Metode HPP: estimasi dari pembelian bahan'),
          200,
          scrollable: scroll,
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Metode HPP: estimasi dari pembelian bahan'),
          findsOneWidget,
        );
      },
    );
  });
}
