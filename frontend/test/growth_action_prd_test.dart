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

  group('PRD F-03, F-04, F-05: Action Plan & Growth Planner', () {
    test('addActionFromProblem menjaga jumlah kartu Action Plan maksimal 5 (F-03)',
        () async {
      final store = DemoLocalStore();
      await store.hydrate();
      final repo = DemoDiagnosisRepository(store);

      expect((await repo.getActionPlans()).length, 5);

      await repo.addActionFromProblem(
        const ProblemSample(
          ruleCode: 'R01',
          title: 'Margin bersih turun 8 poin',
          triggerText: 'Margin turun 8 poin',
          severity: ProblemSeverity.tinggi,
          description: 'Evaluasi harga pokok bahan baku.',
        ),
      );

      final updated = await repo.getActionPlans();
      expect(updated.length, 5);
      expect(updated.first.title, 'Margin bersih turun 8 poin');
    });

    test(
      'previewCapitalProjection selalu berentang, memuat disclaimer F-05, & menangani margin tipis',
      () async {
        final store = DemoLocalStore();
        await store.hydrate();
        final repo = DemoDiagnosisRepository(store);

        final res1 = await repo.previewCapitalProjection(
          goalId: 'alat',
          minInvestRp: 10000000,
          maxInvestRp: 20000000,
          workingCapitalMonths: 1,
        );
        expect(res1.minTotalRp, lessThan(res1.maxTotalRp));
        expect(
          res1.disclaimerText,
          'Rentang ini perkiraan, bukan jaminan pembiayaan.',
        );
        expect(res1.paybackWarning, isNull);

        // Naikkan asumsi modal kerja ke 2 bulan -> total kebutuhan meningkat
        final res2 = await repo.previewCapitalProjection(
          goalId: 'alat',
          minInvestRp: 10000000,
          maxInvestRp: 20000000,
          workingCapitalMonths: 2,
        );
        expect(res2.minTotalRp, greaterThan(res1.minTotalRp));
        expect(res2.maxTotalRp, greaterThan(res1.maxTotalRp));

        // Margin tipis / tren turun -> balik modal "tidak dapat dihitung" + peringatan
        final resThin = await repo.previewCapitalProjection(
          goalId: 'alat',
          minInvestRp: 10000000,
          maxInvestRp: 20000000,
          workingCapitalMonths: 1,
          isMarginThinOrDeclining: true,
        );
        expect(resThin.paybackText, 'tidak dapat dihitung');
        expect(resThin.paybackWarning, isNotNull);
      },
    );

    testWidgets(
      'ActionPlanScreen menampilkan batas 5 kartu & penanda Terverifikasi data (320dp, 130%)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createBussnRouter(
          initialLocation: '/action-plan',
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
        await tester.pumpAndSettle();

        expect(find.textContaining('Maksimal 5 kartu prioritas'), findsOneWidget);
        expect(find.textContaining('terverifikasi data'), findsWidgets);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'GrowthScreen menampilkan gerbang skor 75, banner Belum disarankan, & ubah asumsi modal F-05 (320dp, 130%)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createBussnRouter(
          initialLocation: '/growth',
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
        await tester.pumpAndSettle();

        final scroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;

        // 1. Syarat gerbang kesiapan PRD (skor 75, Keyakinan Tinggi, bebas R05/R06/R07)
        await tester.scrollUntilVisible(
          find.textContaining('Skor Kesiapan minimal 75'),
          180,
          scrollable: scroll,
        );
        expect(find.textContaining('Skor Kesiapan minimal 75'), findsOneWidget);
        expect(find.textContaining('R05'), findsOneWidget);

        // 2. Buka pratinjau terbuka -> banner wajib "Belum disarankan" tampil
        await tester.scrollUntilVisible(
          find.text('Lihat Pratinjau Terbuka'),
          180,
          scrollable: scroll,
        );
        await Scrollable.ensureVisible(
          tester.element(find.text('Lihat Pratinjau Terbuka')),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Pratinjau Terbuka'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Belum disarankan: selesaikan dulu langkah perbaikan.'),
          -260,
          scrollable: scroll,
        );
        expect(
          find.text('Belum disarankan: selesaikan dulu langkah perbaikan.'),
          findsOneWidget,
        );

        // 3. Ubah asumsi proyeksi modal kerja (1 -> 2 bulan) & cek disclaimer wajib F-05
        await tester.scrollUntilVisible(
          find.text('2 bulan pengeluaran'),
          220,
          scrollable: scroll,
        );
        await Scrollable.ensureVisible(
          tester.element(find.text('2 bulan pengeluaran')),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('2 bulan pengeluaran'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Rentang ini perkiraan, bukan jaminan pembiayaan.'),
          200,
          scrollable: scroll,
        );
        expect(
          find.text('Rentang ini perkiraan, bukan jaminan pembiayaan.'),
          findsOneWidget,
        );
        expect(find.textContaining('Modal kerja 2 bulan:'), findsOneWidget);

        // 0 kata terlarang
        for (final forbidden in [
          'layak kredit',
          'pasti disetujui',
          'jaminan pinjaman',
        ]) {
          expect(find.textContaining(forbidden), findsNothing);
        }
        await tester.pumpAndSettle();
      },
    );
  });
}
