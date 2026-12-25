import 'dart:convert';
import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/data/demo/demo_repositories.dart';
import 'package:bussnapp/data/remote/api_client.dart';
import 'package:bussnapp/data/remote/remote_repositories.dart';
import 'package:bussnapp/main.dart';
import 'package:bussnapp/router.dart';
import 'package:bussnapp/widgets/score_gauge.dart';
import 'package:bussnapp/widgets/trend_chart_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'bussn_access_token': 'test-token',
      'bussn_refresh_token': 'test-refresh',
    });
  });

  group('PRD C-01 & C-02: Katalog HPP & Penyesuaian Stok', () {
    test('DemoCatalogStockRepository.adjustStock memperbarui stok termasuk minus',
        () async {
      final store = DemoLocalStore();
      await store.hydrate();
      final repo = DemoCatalogStockRepository(store);

      final items = await repo.getStockItems();
      final first = items.first;
      final beforeQty = first.quantity;

      final plusFive = await repo.adjustStock(first.id, 5);
      expect(plusFive.quantity, beforeQty + 5);

      // Stok boleh minus tanpa diblokir (PRD C-02)
      final negative = await repo.adjustStock(first.id, -(beforeQty + 8));
      expect(negative.quantity, -3);
    });

    test('RemoteCatalogStockRepository.adjustStock memanggil POST /stock/adjust',
        () async {
      Map<String, dynamic>? sentBody;
      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/stock/adjust') && req.method == 'POST') {
          sentBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 'mv-1',
              'item_master_id': 'item-1',
              'delta': '5',
              'reason': 'adjust',
              'occurred_on': '2026-12-25',
            }),
            201,
          );
        }
        if (req.url.path.endsWith('/stock') && req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'item-1',
                  'canonical_name': 'Susu UHT Full Cream 1 L',
                  'unit': 'kotak',
                  'stock_qty': '9',
                  'days_cover': '4.5',
                  'low': false,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final api = BussnApiClient(
        baseUrl: 'http://test.local/api/v1',
        client: mockClient,
      );
      final store = DemoLocalStore();
      await store.hydrate();
      final repo = RemoteCatalogStockRepository(api, store);

      final updated = await repo.adjustStock('item-1', 5);
      expect(sentBody?['item_master_id'], 'item-1');
      expect(sentBody?['delta'], 5);
      expect(sentBody?['reason'], 'adjust');
      expect(updated.quantity, 9);
    });

    testWidgets(
      'CatalogScreen tampilkan peringatan margin < 20% & detail HPP/kemasan; StockScreen dukung penyesuaian cepat (320dp, 130%)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createBussnRouter(
          initialLocation: '/katalog',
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

        // Banner peringatan produk margin < 20% (PRD C-01)
        expect(find.textContaining('produk bermargin < 20%'), findsOneWidget);

        // Buka sheet resep produk pertama -> cek ringkasan HPP & Kemasan
        await tester.tap(find.text('Es Kopi Susu Gula Aren'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Kemasan:'), findsOneWidget);
        expect(
          find.textContaining('otomatis diperbarui saat harga bahan berubah'),
          findsOneWidget,
        );

        // Tutup sheet lalu pindah ke Stok Bahan Baku
        router.go('/stok');
        await tester.pumpAndSettle();

        // Ketuk bahan stok -> muncul sheet penyesuaian stok manual -> tambah +5
        final scroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.textContaining('Stok minus tidak memblokir penjualan'),
          200,
          scrollable: scroll,
        );
        expect(
          find.textContaining('Stok minus tidak memblokir penjualan'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('Susu UHT Full Cream 1 L'),
          -200,
          scrollable: scroll,
        );
        await Scrollable.ensureVisible(
          tester.element(find.text('Susu UHT Full Cream 1 L')),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Susu UHT Full Cream 1 L'));
        await tester.pumpAndSettle();

        expect(find.text('Sesuaikan Stok Bahan'), findsOneWidget);
        await tester.tap(find.text('+5 kotak'));
        await tester.pumpAndSettle();
        expect(find.textContaining('disesuaikan (+5 kotak)'), findsOneWidget);
      },
    );
  });

  group('PRD K3: Isolasi RepaintBoundary & Kelancaran Scroll Laporan/Diagnosis', () {
    testWidgets(
      'TrendChartPreview dan ScoreGauge terisolasi dalam RepaintBoundary untuk 60 fps',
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
        await tester.pumpAndSettle();

        final reportScroll = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byType(TrendChartPreview),
          200,
          scrollable: reportScroll,
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(TrendChartPreview),
            matching: find.byType(RepaintBoundary),
          ),
          findsWidgets,
        );

        // Pindah ke Diagnosis dan cek RepaintBoundary pada ScoreGauge
        router.go('/diagnosis');
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(ScoreGauge),
            matching: find.byType(RepaintBoundary),
          ),
          findsWidgets,
        );
      },
    );
  });
}
