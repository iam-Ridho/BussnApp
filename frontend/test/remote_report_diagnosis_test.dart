import 'dart:convert';
import 'package:bussnapp/core/pdf/bank_ready_pdf_builder.dart';
import 'package:bussnapp/data/demo/demo_local_store.dart';
import 'package:bussnapp/data/remote/api_client.dart';
import 'package:bussnapp/data/remote/remote_repositories.dart';
import 'package:bussnapp/domain/models/app_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'bussn_access_token': 'test-access-token',
      'bussn_refresh_token': 'test-refresh-token',
    });
  });

  group('RemoteReportRepository (Integrasi API FastAPI)', () {
    test(
      'getCustomRangeReport memetakan Laba Rugi, Arus Kas runway tak terhingga, Neraca, & Tren',
      () async {
        final mockClient = MockClient((req) async {
          expect(req.headers['Authorization'], 'Bearer test-access-token');
          if (req.url.path.endsWith('/reports/profit-loss')) {
            return http.Response(
              jsonEncode({
                'period_start': '2026-12-01',
                'period_end': '2026-12-14',
                'hari_data': 14,
                'omzet': 10000000,
                'hpp': 4500000,
                'hpp_method': 'katalog',
                'hpp_label': 'dari katalog',
                'laba_kotor': 5500000,
                'opex_by_category': {'sewa': 1000000, 'listrik': 500000},
                'opex_total': 1500000,
                'laba_operasional': 4000000,
                'gm': '0.550',
                'nm': '0.400',
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/reports/cash-flow')) {
            return http.Response(
              jsonEncode({
                'period_start': '2026-12-01',
                'period_end': '2026-12-14',
                'kas_masuk': 10000000,
                'kas_keluar': 0,
                'arus_bersih': 10000000,
                'saldo_akhir': 14500000,
                'burn_bulanan': 0,
                'runway_bulan': null,
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/reports/balance-sheet')) {
            return http.Response(
              jsonEncode({
                'as_of': '2026-12-14',
                'aset': {
                  'kas': 14500000,
                  'stok': 2500000,
                  'tetap': 8000000,
                  'total': 25000000,
                },
                'utang': 1000000,
                'modal': 24000000,
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/reports/trends')) {
            return http.Response(
              jsonEncode({
                'range': '30d',
                'granularity': 'harian',
                'start': '2026-12-01',
                'end': '2026-12-14',
                'series': [
                  {
                    'date': '2026-12-01',
                    'omzet': 1000000,
                    'pengeluaran': 400000,
                    'margin': '0.60',
                  },
                  {
                    'date': '2026-12-14',
                    'omzet': 1500000,
                    'pengeluaran': 500000,
                    'margin': '0.66',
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
        final repo = RemoteReportRepository(api, store);

        final period = await repo.getCustomRangeReport(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 14),
        );

        expect(period.id, 'custom');
        expect(period.hppMethodLabel, 'dari katalog');
        expect(period.grossMarginText, '55,0%');
        expect(period.netMarginText, '40,0%');
        expect(period.runwayText, 'tak terhingga');
        expect(period.granularityLabel, 'Harian');
        expect(period.bars.length, 2);
        expect(period.expenseBars.length, 2);
        expect(period.marginBars.length, 2);
      },
    );

    test('exportPdf memanggil /reports/bank-pack & merakit PDF valid < 2 MB',
        () async {
      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/reports/bank-pack')) {
          return http.Response(
            jsonEncode({
              'generated_at': '2026-12-25T10:00:00Z',
              'period_start': '2026-12-01',
              'period_end': '2026-12-25',
              'data_version': 5,
              'profil': {
                'nama_usaha': 'Kedai Kopi Nusantara',
                'jenis_usaha': 'Kuliner',
                'lama_usaha_bulan': 18,
                'jumlah_karyawan': 3,
                'nib_status': 'punya',
                'rekening_terpisah': true,
              },
              'skor': {
                'as_of': '2026-12-25',
                'score': 82,
                'category': 'Siap Berkembang',
                'is_provisional': false,
                'confidence_label': 'Tinggi: 65 hari data',
                'hari_data': 65,
              },
              'indikator': [],
              'laba_rugi': {
                'period_start': '2026-12-01',
                'period_end': '2026-12-25',
                'hari_data': 25,
                'omzet': 20000000,
                'hpp': 9000000,
                'hpp_method': 'katalog',
                'hpp_label': 'dari katalog',
                'laba_kotor': 11000000,
                'opex_by_category': {},
                'opex_total': 4000000,
                'laba_operasional': 7000000,
                'gm': '0.55',
                'nm': '0.35',
              },
              'arus_kas': {
                'period_start': '2026-12-01',
                'period_end': '2026-12-25',
                'kas_masuk': 20000000,
                'kas_keluar': 13000000,
                'arus_bersih': 7000000,
                'saldo_akhir': 15000000,
                'burn_bulanan': 5000000,
                'runway_bulan': '3.0',
              },
              'neraca': {
                'as_of': '2026-12-25',
                'aset': {
                  'kas': 15000000,
                  'stok': 3000000,
                  'tetap': 10000000,
                  'total': 28000000,
                },
                'utang': 2000000,
                'modal': 26000000,
              },
              'tren': {
                'range': '6m',
                'granularity': 'mingguan',
                'start': '2026-07-01',
                'end': '2026-12-25',
                'series': [],
              },
              'asumsi': [],
              'catatan': [],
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
      final repo = RemoteReportRepository(api, store);

      final outcome = await repo.exportPdf('live');

      expect(ascii.decode(outcome.pdfBytes.sublist(0, 5)), '%PDF-');
      expect(outcome.sizeBytes, lessThan(BankReadyPdfBuilder.maxAllowedBytes));
      expect(outcome.fileName, contains('kedai_kopi_nusantara'));
      expect(outcome.dataDays, 65);
      expect(outcome.isDataInsufficient, isFalse);
      expect(outcome.hppMethodLabel, 'dari katalog');
    });
  });

  group('RemoteDiagnosisRepository (Integrasi API FastAPI)', () {
    test(
      'getDiagnosis, markAnomaly, & previewCapitalProjection memanggil endpoint nyata',
      () async {
        String? patchedAnomalyPath;
        Map<String, dynamic>? patchedAnomalyBody;
        Map<String, dynamic>? projectionBody;

        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/diagnosis')) {
            return http.Response(
              jsonEncode({
                'as_of': '2026-12-25',
                'data_version': 3,
                'score': 78,
                'category': 'Cukup Siap',
                'color': 'kuning',
                'is_provisional': false,
                'n_ind': 7,
                'hari_data': 45,
                'diagnosis_awal': false,
                'confidence': {
                  'k': '0.76',
                  'level': 'tinggi',
                  'label': 'Tinggi: 45 hari data',
                  'reason': 'Catatan rutin 45 hari',
                },
                'indicators': [
                  {
                    'code': 'P',
                    'name': 'Profitabilitas',
                    'weight': '0.20',
                    'available': true,
                    'score': 82,
                    'color': 'hijau',
                    'missing_requirement': null,
                    'inputs': {'nm': '0.28', 'gm': '0.52'},
                  },
                ],
                'breakeven': {
                  'dapat_dihitung': true,
                  'keterangan': 'Di atas titik impas',
                  'biaya_tetap_bulanan': 3600000,
                  'cmr': '0.52',
                  'bep_harian': 230000,
                  'bep_unit': 13,
                  'omzet_rata_harian': 650000,
                  'rasio_aman': '2.8',
                  'peringatan': false,
                },
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/diagnosis/gate')) {
            return http.Response(
              jsonEncode({
                'met': true,
                'reasons': [],
                'score': 78,
                'score_min': 75,
                'confidence_level': 'tinggi',
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/diagnosis/history')) {
            return http.Response(
              jsonEncode({
                'snapshots': [
                  {'month': '2026-12-01', 'score': 78},
                  {'month': '2026-11-01', 'score': 70},
                ],
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/problems')) {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'rule_id': 'R03',
                    'severity': 'tinggi',
                    'dampak': 5,
                    'kemudahan': 4,
                    'priority': 20,
                    'facts': {
                      'title': 'Uang pribadi tercampur',
                      'pemicu': '18% pengeluaran pribadi',
                    },
                  },
                ],
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/anomalies') && req.method == 'GET') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'anom-uuid-1',
                    'code': 'A02',
                    'severity': 'tinggi',
                    'summary': 'Harga Susu UHT naik 20%',
                    'facts': {
                      'median_lama': 15000,
                      'harga_baru': 18000,
                      'merchant': 'Toko Jaya',
                    },
                    'status': 'baru',
                    'created_at': '2026-12-25T08:00:00Z',
                  },
                ],
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/anomalies/anom-uuid-1') &&
              req.method == 'PATCH') {
            patchedAnomalyPath = req.url.path;
            patchedAnomalyBody = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(jsonEncode({'id': 'anom-uuid-1'}), 200);
          }
          if (req.url.path.endsWith('/ai/narrative')) {
            return http.Response(
              jsonEncode({
                'narrative': 'Skor 78/100 menunjukkan kinerja stabil selama 45 hari.',
                'highlights': [],
                'caveat': '',
                'fallback_used': false,
                'fallback_reason': null,
                'label': null,
                'cached': false,
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/growth/projection')) {
            projectionBody = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'goal': 'tambah_alat',
                'modal_kerja': {
                  'min': 3730000,
                  'maks': 3730000,
                  'display': 'Rp3.730.000 sampai Rp3.730.000',
                },
                'kebutuhan_min': 15103000,
                'kebutuhan_maks': 26103000,
                'kebutuhan_display': 'Rp15.103.000 sampai Rp26.103.000',
                'payback_min': '3.1',
                'payback_maks': '5.4',
                'payback_display': '3,1 bulan sampai 5,4 bulan',
                'payback_note': null,
                'warnings': [],
                'assumptions': [],
                'gate': {'met': true, 'reasons': []},
                'hari_data': 45,
                'min_data_met': true,
                'disclaimer': 'Rentang ini perkiraan, bukan jaminan pembiayaan.',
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
        final repo = RemoteDiagnosisRepository(api, store);

        final diag = await repo.getDiagnosis(DemoScenario.minggu3);
        expect(diag.score, 78);
        expect(diag.dataDays, 45);
        expect(diag.growthUnlocked, isTrue);
        expect(diag.monthlyScoreTrend.length, 2);
        expect(diag.monthlyScoreTrend.first.day, 'Nov');
        expect(diag.monthlyScoreTrend.last.day, 'Des');
        expect(diag.anomalies.length, 1);
        expect(diag.anomalies.first.ruleId, 'A02');
        expect(diag.problems.first.ruleCode, 'R03');
        expect(diag.problems.first.priorityScore, 20);
        expect(diag.bepSafetyRatioText, contains('2,8x'));
        expect(diag.narrative.aiText, contains('78/100'));

        // Uji PATCH /anomalies/{id}
        await repo.markAnomaly('anom-uuid-1', AnomalyFeedback.wajar);
        expect(patchedAnomalyPath, endsWith('/anomalies/anom-uuid-1'));
        expect(patchedAnomalyBody?['status'], 'wajar');

        // Uji POST /growth/projection
        final proj = await repo.previewCapitalProjection(
          goalId: 'alat',
          minInvestRp: 10000000,
          maxInvestRp: 20000000,
          workingCapitalMonths: 1,
        );
        expect(projectionBody?['goal'], 'tambah_alat');
        expect(proj.minTotalRp, 15103000);
        expect(proj.maxTotalRp, 26103000);
        expect(proj.disclaimerText, 'Rentang ini perkiraan, bukan jaminan pembiayaan.');
      },
    );
  });
}
