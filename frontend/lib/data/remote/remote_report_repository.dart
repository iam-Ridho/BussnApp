part of 'remote_repositories.dart';

class RemoteReportRepository implements ReportRepository {
  RemoteReportRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  ReportPeriodSample _emptyLiveReport() => const ReportPeriodSample(
        id: 'live',
        label: 'Bulan Berjalan',
        dateRange: '-',
        netProfitText: 'Rp0',
        netProfitDelta: 'Omzet Rp0',
        netCashText: 'Rp0',
        netCashDelta: 'Saldo akhir kas Rp0',
        totalAssetsText: 'Rp0',
        balanceCheckText: 'Modal Rp0',
        chartTitle: 'Tren Omzet (Server)',
        chartUnit: 'x Rp500 rb',
        chartMaxY: 8,
        bars: [],
        profitLossLines: [],
        cashFlowLines: [],
        balanceSheetLines: [],
      );

  Future<ReportPeriodSample> _fetchPeriodSample({
    required String id,
    required String label,
    required String from,
    required String to,
    required String trendRange,
  }) async {
    final results = await Future.wait<dynamic>([
      _api.get('/reports/profit-loss', query: {'from': from, 'to': to}),
      _api.get('/reports/cash-flow', query: {'from': from, 'to': to}),
      _api.get('/reports/balance-sheet', query: {'as_of': to}),
      _api.get('/reports/trends', query: {'range': trendRange}),
    ]);

    final pl = results[0] as Map<String, dynamic>;
    final cf = results[1] as Map<String, dynamic>;
    final bs = results[2] as Map<String, dynamic>;
    final res = results[3] as Map<String, dynamic>?;

    final omzet = (pl['omzet'] as num?)?.toInt() ?? 0;
    final hpp = (pl['hpp'] as num?)?.toInt() ?? 0;
    final labaKotor = (pl['laba_kotor'] as num?)?.toInt() ?? (omzet - hpp);
    final opexTotal = (pl['opex_total'] as num?)?.toInt() ?? 0;
    final labaOp = (pl['laba_operasional'] as num?)?.toInt() ?? 0;
    final arusBersih = (cf['arus_bersih'] as num?)?.toInt() ?? 0;
    final saldoAkhir = (cf['saldo_akhir'] as num?)?.toInt() ?? 0;
    final runwayRaw = cf['runway_bulan'];
    final runwayNum =
        runwayRaw != null ? double.tryParse('$runwayRaw') : null;
    final runwayLabel = runwayNum == null
        ? 'Tak terhingga'
        : '${runwayNum.toStringAsFixed(1).replaceAll('.', ',')} bulan';

    final aset = bs['aset'] as Map<String, dynamic>? ?? const {};
    final kas = (aset['kas'] as num?)?.toInt() ?? 0;
    final stok = (aset['stok'] as num?)?.toInt() ?? 0;
    final tetap = (aset['tetap'] as num?)?.toInt() ?? 0;
    final totalAset = (aset['total'] as num?)?.toInt() ?? (kas + stok + tetap);
    final utang = (bs['utang'] as num?)?.toInt() ?? 0;
    final modal = (bs['modal'] as num?)?.toInt() ?? 0;

    final series = (res?['series'] as List<dynamic>? ?? const []);
    final liveBars = series.map((raw) {
      final m = raw as Map<String, dynamic>;
      final rawDate = (m['date'] as String?) ?? '';
      final parts = rawDate.split('-');
      final dateLabel =
          parts.length == 3 ? '${parts[2]}/${parts[1]}' : rawDate;
      final omzetVal = ((m['omzet'] as num?)?.toDouble() ?? 0) / 500000.0;
      return TrendBarSample(dateLabel, omzetVal);
    }).toList();
    final maxY = liveBars.fold<double>(
      8,
      (mx, b) => b.value + 1 > mx ? b.value + 1 : mx,
    );

    return ReportPeriodSample(
      id: id,
      label: label,
      dateRange: '$from s.d. $to',
      netProfitText: formatRupiah(labaOp),
      netProfitDelta: 'Omzet ${formatRupiah(omzet)}',
      netCashText: formatRupiah(arusBersih),
      netCashDelta: 'Kas ${formatRupiah(saldoAkhir)} • Runway $runwayLabel',
      totalAssetsText: formatRupiah(totalAset),
      balanceCheckText: 'Modal ${formatRupiah(modal)}',
      chartTitle: 'Tren Omzet ($label)',
      chartUnit: 'x Rp500 rb',
      chartMaxY: maxY,
      bars: liveBars,
      profitLossLines: [
        ReportLineSample(label: 'Omzet Penjualan', amountText: formatRupiah(omzet)),
        ReportLineSample(
          label: 'HPP (${pl['hpp_method'] ?? 'estimasi'})',
          amountText: formatRupiah(hpp),
          isNegative: true,
        ),
        ReportLineSample(
          label: 'Laba Kotor',
          amountText: formatRupiah(labaKotor),
        ),
        ReportLineSample(
          label: 'Biaya Operasional',
          amountText: formatRupiah(opexTotal),
          isNegative: true,
        ),
        ReportLineSample(
          label: 'Laba Operasional',
          amountText: formatRupiah(labaOp),
          isTotal: true,
          isPositive: labaOp >= 0,
        ),
      ],
      cashFlowLines: [
        ReportLineSample(
          label: 'Kas Masuk',
          amountText: formatRupiah((cf['kas_masuk'] as num?)?.toInt() ?? 0),
        ),
        ReportLineSample(
          label: 'Kas Keluar',
          amountText: formatRupiah((cf['kas_keluar'] as num?)?.toInt() ?? 0),
          isNegative: true,
        ),
        ReportLineSample(
          label: 'Saldo Akhir Kas',
          amountText: formatRupiah(saldoAkhir),
          isTotal: true,
        ),
        ReportLineSample(
          label: 'Runway Kas',
          amountText: runwayLabel,
          isTotal: true,
          isPositive: true,
        ),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Kas & Setara Kas', amountText: formatRupiah(kas)),
        ReportLineSample(label: 'Nilai Stok Bahan', amountText: formatRupiah(stok)),
        ReportLineSample(label: 'Aset Tetap', amountText: formatRupiah(tetap)),
        ReportLineSample(label: 'Total Aset', amountText: formatRupiah(totalAset)),
        ReportLineSample(
          label: 'Total Utang',
          amountText: formatRupiah(utang),
          isNegative: utang > 0,
        ),
        ReportLineSample(
          label: 'Modal Bersih',
          amountText: formatRupiah(modal),
          isTotal: true,
        ),
      ],
    );
  }

  @override
  Future<List<ReportPeriodSample>> getAllPeriods() async {
    if (!await _api.hasToken()) return [_emptyLiveReport()];
    try {
      final now = DateTime.now();
      final today = _iso(now);
      final monthStart = _iso(DateTime(now.year, now.month, 1));
      final d7 = _iso(now.subtract(const Duration(days: 6)));
      final d30 = _iso(now.subtract(const Duration(days: 29)));
      final d90 = _iso(now.subtract(const Duration(days: 89)));
      final m6 = _iso(now.subtract(const Duration(days: 179)));
      final y1 = _iso(now.subtract(const Duration(days: 364)));

      return await Future.wait([
        _fetchPeriodSample(
          id: 'bulan_ini',
          label: 'Bulan Ini',
          from: monthStart,
          to: today,
          trendRange: '30d',
        ),
        _fetchPeriodSample(
          id: '7d',
          label: '7 Hari',
          from: d7,
          to: today,
          trendRange: '30d',
        ),
        _fetchPeriodSample(
          id: '30d',
          label: '30 Hari',
          from: d30,
          to: today,
          trendRange: '30d',
        ),
        _fetchPeriodSample(
          id: '90d',
          label: '90 Hari',
          from: d90,
          to: today,
          trendRange: '3m',
        ),
        _fetchPeriodSample(
          id: '6m',
          label: '6 Bulan',
          from: m6,
          to: today,
          trendRange: '6m',
        ),
        _fetchPeriodSample(
          id: '1y',
          label: '1 Tahun',
          from: y1,
          to: today,
          trendRange: '1y',
        ),
      ]);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return [_emptyLiveReport()];
      rethrow;
    }
  }

  @override
  Future<ReportPeriodSample> fetchPeriodRange({
    required DateTime from,
    required DateTime to,
    String trendRange = '30d',
    String? label,
  }) async {
    final fromIso = _iso(from);
    final toIso = _iso(to);
    return _fetchPeriodSample(
      id: 'custom:$fromIso:$toIso',
      label: label ?? '${from.day}/${from.month}–${to.day}/${to.month}',
      from: fromIso,
      to: toIso,
      trendRange: trendRange,
    );
  }

  @override
  Future<ReportPeriodSample> getReport(String periodId) async {
    final all = await getAllPeriods();
    return all.firstWhere((e) => e.id == periodId, orElse: () => all.first);
  }

  (String, String) _resolvePeriodRange(String periodId) {
    final now = DateTime.now();
    final today = _iso(now);
    if (periodId.startsWith('custom:')) {
      final parts = periodId.split(':');
      if (parts.length == 3) return (parts[1], parts[2]);
    }
    return switch (periodId) {
      '7d' => (_iso(now.subtract(const Duration(days: 6))), today),
      '30d' => (_iso(now.subtract(const Duration(days: 29))), today),
      '90d' => (_iso(now.subtract(const Duration(days: 89))), today),
      '6m' => (_iso(now.subtract(const Duration(days: 179))), today),
      '1y' => (_iso(now.subtract(const Duration(days: 364))), today),
      _ => (_iso(DateTime(now.year, now.month, 1)), today),
    };
  }

  @override
  Future<PdfExportOutcome> exportPdf(String periodId) async {
    final today = _todayIso();
    final (from, to) = _resolvePeriodRange(periodId);
    final pack = await _api.get(
      '/reports/bank-pack',
      query: {'from': from, 'to': to},
    ) as Map<String, dynamic>;

    final profil = pack['profil'] as Map<String, dynamic>? ?? const {};
    final skor = pack['skor'] as Map<String, dynamic>? ?? const {};
    final pl = pack['laba_rugi'] as Map<String, dynamic>? ?? const {};
    final cf = pack['arus_kas'] as Map<String, dynamic>? ?? const {};
    final bs = pack['neraca'] as Map<String, dynamic>? ?? const {};
    final aset = bs['aset'] as Map<String, dynamic>? ?? const {};
    final asumsi = (pack['asumsi'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    final catatan = (pack['catatan'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();

    final hariData = (skor['hari_data'] as num?)?.toInt() ?? 0;
    final bizName = (profil['nama_usaha'] as String?)?.trim().isNotEmpty == true
        ? profil['nama_usaha'] as String
        : _localStore.profile.businessName;
    final periodStart = (pack['period_start'] as String?) ?? from;
    final periodEnd = (pack['period_end'] as String?) ?? today;

    int numVal(Map<String, dynamic> m, String key) =>
        (m[key] as num?)?.toInt() ?? 0;

    pw.Widget pdfRow(String label, String value, {bool bold = false}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                ),
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ],
        ),
      );
    }

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'BussnApp • Laporan Keuangan Siap-Bank',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Usaha: $bizName (${profil['jenis_usaha'] ?? '-'})',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                  pw.Text(
                    'Periode: $periodStart s.d. $periodEnd • Dicetak: $today',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              if (hariData < 30)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.amber100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    'Data belum cukup ($hariData hari)',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          pw.Divider(height: 18),
          pw.Text(
            '1. Laba Rugi',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pdfRow('Omzet Penjualan', formatRupiah(numVal(pl, 'omzet'))),
          pdfRow(
            'HPP (${pl['hpp_label'] ?? pl['hpp_method'] ?? 'estimasi'})',
            formatRupiah(numVal(pl, 'hpp')),
          ),
          pdfRow('Laba Kotor', formatRupiah(numVal(pl, 'laba_kotor'))),
          pdfRow('Biaya Operasional', formatRupiah(numVal(pl, 'opex_total'))),
          pdfRow(
            'Laba Operasional',
            formatRupiah(numVal(pl, 'laba_operasional')),
            bold: true,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            '2. Arus Kas',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pdfRow('Kas Masuk', formatRupiah(numVal(cf, 'kas_masuk'))),
          pdfRow('Kas Keluar', formatRupiah(numVal(cf, 'kas_keluar'))),
          pdfRow('Arus Bersih', formatRupiah(numVal(cf, 'arus_bersih'))),
          pdfRow(
            'Saldo Akhir Kas',
            formatRupiah(numVal(cf, 'saldo_akhir')),
            bold: true,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            '3. Neraca Sederhana',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pdfRow('Kas', formatRupiah(numVal(aset, 'kas'))),
          pdfRow('Nilai Stok', formatRupiah(numVal(aset, 'stok'))),
          pdfRow('Aset Tetap', formatRupiah(numVal(aset, 'tetap'))),
          pdfRow('Total Utang', formatRupiah(numVal(bs, 'utang'))),
          pdfRow(
            'Modal Bersih',
            formatRupiah(numVal(bs, 'modal')),
            bold: true,
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Skor Kesiapan Usaha: ${skor['score'] ?? 0}/100 (${skor['category'] ?? '-'})',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Tingkat Keyakinan: ${skor['confidence_label'] ?? '-'}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
          if (asumsi.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              'Asumsi Perhitungan',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            for (final a in asumsi)
              pw.Text('• $a', style: const pw.TextStyle(fontSize: 9)),
          ],
          if (catatan.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Catatan & Disclaimer',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            for (final c in catatan)
              pw.Text('• $c', style: const pw.TextStyle(fontSize: 9)),
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    return PdfExportOutcome(
      fileName: 'Laporan_BussnApp_${periodStart}_$periodEnd.pdf',
      periodLabel: '$periodStart s.d. $periodEnd',
      generatedAtText: today,
      pdfBytes: bytes,
    );
  }
}

