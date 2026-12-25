import 'dart:convert';
import 'dart:typed_data';
import 'package:bussnapp/core/pdf/bank_ready_pdf_builder.dart';
import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/data/demo/demo_repositories.dart';
import 'package:bussnapp/data/demo/demo_scenarios.dart';
import 'package:bussnapp/data/dummy.dart';
import 'package:bussnapp/domain/models/app_models.dart';
import 'package:bussnapp/screens/report_pdf_preview_screen.dart';
import 'package:bussnapp/state/app_providers.dart';
import 'package:bussnapp/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('PRD D-05: Generator PDF Siap-Bank', () {
    test('menghasilkan PDF valid < 2 MB, < 5 detik, dan bebas kata terlarang',
        () async {
      final store = DemoLocalStore();
      await store.hydrate();
      final repo = DemoReportRepository(store);

      final outcome = await repo.exportPdf('des2026');

      // Header binary PDF resmi (%PDF-)
      expect(outcome.pdfBytes.length, greaterThan(500));
      expect(ascii.decode(outcome.pdfBytes.sublist(0, 5)), '%PDF-');

      // Target PRD D-05: < 2 MB dan selesai < 5 detik
      expect(outcome.sizeBytes, outcome.pdfBytes.lengthInBytes);
      expect(outcome.sizeBytes, lessThan(BankReadyPdfBuilder.maxAllowedBytes));
      expect(outcome.durationMs, lessThan(5000));

      // Metadata lengkap
      expect(outcome.fileName, endsWith('.pdf'));
      expect(outcome.periodLabel, 'Des 2026');
      expect(outcome.hppMethodLabel, 'dari katalog');
      expect(outcome.dataDays, 28);
      expect(outcome.isDataInsufficient, isTrue);
      expect(outcome.insufficientDataLabel, 'Data belum cukup (28 hari)');
    });

    test('label "Data belum cukup (n hari)" muncul < 30 hari dan hilang >= 30 hari',
        () async {
      final report = BussnDummyData4A.periods.first;

      for (final scenario in DemoScenario.values) {
        final diag = DemoScenarios.forScenario(scenario);
        final payload = BankReadyPdfPayload(
          ownerName: 'Said',
          businessName: 'Kedai Minuman Said',
          businessCategory: 'Kuliner & Minuman',
          nibStatus: 'Dalam proses',
          separationStatus: 'Sebagian terpisah',
          report: report,
          diagnosis: diag,
          generatedAt: DateTime(2026, 12, 24),
          disclaimerText: BussnDummy.disclaimerText,
        );

        final auditText = BankReadyPdfBuilder.buildAuditText(payload);

        // Semua elemen wajib PRD D-05 hadir
        expect(auditText, contains('Kedai Minuman Said'));
        expect(auditText, contains('Asumsi HPP: dari katalog'));
        expect(auditText, contains('1. Laba Rugi'));
        expect(auditText, contains('2. Arus Kas'));
        expect(auditText, contains('3. Neraca Sederhana'));
        expect(auditText, contains('Skor Kesiapan Usaha: ${diag.score}/100'));
        expect(auditText, contains('Tingkat Keyakinan:'));
        expect(auditText, contains(BussnDummy.disclaimerText));

        // 0 kata terlarang
        for (final term in BankReadyPdfBuilder.forbiddenTerms) {
          expect(auditText.toLowerCase(), isNot(contains(term)));
        }

        // Aturan batas 30 hari data
        if (diag.dataDays < 30) {
          expect(
            auditText,
            contains('Data belum cukup (${diag.dataDays} hari)'),
          );
        } else {
          expect(auditText, isNot(contains('Data belum cukup')));
        }

        final bytes = await BankReadyPdfBuilder.build(payload);
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
        expect(bytes.lengthInBytes, lessThan(BankReadyPdfBuilder.maxAllowedBytes));
      }
    });

    test('assertCompliance menolak konten yang memuat kata terlarang', () {
      final payload = BankReadyPdfPayload(
        ownerName: 'Said',
        businessName: 'Usaha Layak Kredit Instan',
        businessCategory: 'Kuliner',
        nibStatus: 'Aktif',
        separationStatus: 'Terpisah',
        report: BussnDummyData4A.periods.first,
        diagnosis: DemoScenarios.forScenario(DemoScenario.bulan3),
        generatedAt: DateTime(2026, 12, 24),
        disclaimerText: BussnDummy.disclaimerText,
      );

      expect(
        () => BankReadyPdfBuilder.assertCompliance(payload),
        throwsStateError,
      );
    });

    testWidgets(
      'ReportPdfPreviewScreen menampilkan metadata PRD & mengekspor PDF asli (320dp, 130%)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final store = DemoLocalStore();
        await store.hydrate();

        Uint8List? sharedBytes;
        String? sharedFileName;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              demoLocalStoreProvider.overrideWithValue(store),
            ],
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                theme: BussnTheme.light(),
                home: ReportPdfPreviewScreen(
                  periodId: 'des2026',
                  onSharePdf: (bytes, fileName) async {
                    sharedBytes = bytes;
                    sharedFileName = fileName;
                    return true;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Pratinjau PDF'), findsOneWidget);
        expect(
          find.textContaining('Data belum cukup (28 hari)'),
          findsOneWidget,
        );

        final scroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;

        await tester.scrollUntilVisible(
          find.text('Asumsi HPP: dari katalog'),
          200,
          scrollable: scroll,
        );
        expect(find.text('Asumsi HPP: dari katalog'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Kembali ke Laporan'),
          240,
          scrollable: scroll,
        );
        await tester.ensureVisible(find.text('Unduh & Bagikan PDF'));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.textContaining('Keyakinan:'), findsOneWidget);
        expect(find.text(BussnDummy.disclaimerText), findsOneWidget);

        await tester.tap(find.text('Unduh & Bagikan PDF'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(sharedBytes, isNotNull);
        expect(ascii.decode(sharedBytes!.sublist(0, 5)), '%PDF-');
        expect(sharedFileName, endsWith('.pdf'));
        expect(find.textContaining('PDF siap-bank dibagikan'), findsOneWidget);
      },
    );
  });
}
