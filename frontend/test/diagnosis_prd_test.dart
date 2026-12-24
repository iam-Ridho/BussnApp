import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/data/demo/demo_repositories.dart';
import 'package:bussnapp/domain/models/app_models.dart';
import 'package:bussnapp/main.dart';
import 'package:bussnapp/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('PRD E1–E3 & F-01: Layar Diagnosis Lengkap', () {
    testWidgets(
      'Minggu 3 menampilkan Narasi AI, Cara hitung indikator, Rasio aman BEP, Lonjakan A01/A02, & Prioritas (320dp, 130%)',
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
        await tester.pumpAndSettle();

        final scroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;

        // 1. Narasi AI aktif (F-01)
        await tester.scrollUntilVisible(
          find.text('Dijelaskan oleh AI'),
          200,
          scrollable: scroll,
        );
        expect(find.text('Dijelaskan oleh AI'), findsOneWidget);

        // 2. Indikator pertama (terbuka default) menampilkan rumus & nilai masukan (E1-02)
        await tester.scrollUntilVisible(
          find.textContaining('Cara hitung:'),
          220,
          scrollable: scroll,
        );
        expect(find.textContaining('Cara hitung:'), findsWidgets);
        expect(find.textContaining('Nilai masukan:'), findsWidgets);

        // 3. Skor Tren Bulanan < 2 bulan menampilkan pesan syarat minimal 2 bulan (E1-04)
        await tester.scrollUntilVisible(
          find.textContaining('Butuh minimal 2 bulan data skor non-sementara'),
          220,
          scrollable: scroll,
        );
        expect(
          find.textContaining('Butuh minimal 2 bulan data skor non-sementara'),
          findsOneWidget,
        );

        // 4. Titik Impas menampilkan Rasio aman (E2-02)
        await tester.scrollUntilVisible(
          find.textContaining('Rasio aman:'),
          220,
          scrollable: scroll,
        );
        expect(find.textContaining('Rasio aman: 3,9x'), findsOneWidget);

        // 5. Deteksi Lonjakan A01/A02 & interaksi tombol Wajar / Salah catat (E3-02)
        await tester.scrollUntilVisible(
          find.text('Deteksi Lonjakan Biaya & Harga'),
          220,
          scrollable: scroll,
        );
        expect(find.text('Deteksi Lonjakan Biaya & Harga'), findsOneWidget);
        expect(find.textContaining('A02'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Wajar').first,
          160,
          scrollable: scroll,
        );
        await Scrollable.ensureVisible(
          tester.element(find.text('Wajar').first),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Wajar').first);
        await tester.pumpAndSettle();
        expect(find.text('Ditandai: Wajar'), findsOneWidget);

        // 6. Prioritas Dampak & Kemudahan pada kartu masalah (E3-03)
        await tester.scrollUntilVisible(
          find.text('Dampak 5/5'),
          220,
          scrollable: scroll,
        );
        expect(find.text('Dampak 5/5'), findsOneWidget);
        expect(find.text('Kemudahan 4/5'), findsOneWidget);
        expect(find.text('Prioritas 20/25'), findsOneWidget);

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

    testWidgets(
      'Izin AI mati beralih ke "Penjelasan otomatis sederhana" & skenario Bulan 3 tampilkan Tren Skor Bulanan',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final store = DemoLocalStore();
        await store.hydrate();
        final authRepo = DemoAuthProfileRepository(store);
        await authRepo.setAiConsent(false);
        await authRepo.setScenario(DemoScenario.bulan3);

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
            child: BussnApp(router: router, initialStore: store),
          ),
        );
        await tester.pumpAndSettle();

        final scroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;

        // Fallback F-01 saat izin AI mati
        await tester.scrollUntilVisible(
          find.text('Penjelasan otomatis sederhana'),
          200,
          scrollable: scroll,
        );
        expect(find.text('Penjelasan otomatis sederhana'), findsOneWidget);
        expect(find.text('Dijelaskan oleh AI'), findsNothing);

        // Grafik Tren Skor Bulanan muncul pada Bulan 3 (>= 2 bulan data)
        await tester.scrollUntilVisible(
          find.text('Tren Skor Bulanan'),
          240,
          scrollable: scroll,
        );
        expect(find.text('Tren Skor Bulanan'), findsOneWidget);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Hari pertama menampilkan badge "Skor sementara (3 dari 7 indikator)" (E1-01)',
      (WidgetTester tester) async {
        final store = DemoLocalStore();
        await store.hydrate();
        final authRepo = DemoAuthProfileRepository(store);
        await authRepo.setScenario(DemoScenario.hariPertama);

        final router = createBussnRouter(
          initialLocation: '/diagnosis',
          splashAutoNavigate: false,
        );

        await tester.pumpWidget(BussnApp(router: router, initialStore: store));
        await tester.pumpAndSettle();

        expect(
          find.text('Skor sementara (3 dari 7 indikator)'),
          findsOneWidget,
        );
      },
    );
  });
}
