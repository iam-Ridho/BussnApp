import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../data/dummy.dart';
import '../../domain/models/app_models.dart';

/// Muatan data siap tampil untuk membangun PDF siap-bank (PRD D-05).
/// Tidak menjalankan rumus bisnis apa pun — seluruh angka berasal dari repository/server.
class BankReadyPdfPayload {
  const BankReadyPdfPayload({
    required this.ownerName,
    required this.businessName,
    required this.businessCategory,
    required this.nibStatus,
    required this.separationStatus,
    required this.report,
    required this.diagnosis,
    required this.generatedAt,
    required this.disclaimerText,
  });

  final String ownerName;
  final String businessName;
  final String businessCategory;
  final String nibStatus;
  final String separationStatus;
  final ReportPeriodSample report;
  final DiagnosisScenarioSnapshot diagnosis;
  final DateTime generatedAt;
  final String disclaimerText;

  bool get isDataInsufficient => diagnosis.dataDays < 30;

  String? get insufficientDataLabel =>
      isDataInsufficient ? 'Data belum cukup (${diagnosis.dataDays} hari)' : null;
}

/// Generator dokumen PDF siap-bank (PRD D-05):
/// - Ukuran target < 2 MB, durasi < 5 detik.
/// - Memuat identitas usaha, periode, Laba Rugi, Arus Kas, Neraca,
///   skor & tingkat keyakinan, asumsi HPP, tanggal cetak, disclaimer wajib,
///   serta label "Data belum cukup (n hari)" bila data < 30 hari.
/// - Bebas kata terlarang ("layak kredit", "pasti disetujui", "jaminan pinjaman").
abstract final class BankReadyPdfBuilder {
  static const int maxAllowedBytes = 2 * 1024 * 1024; // 2 MB (PRD D-05)

  static const List<String> forbiddenTerms = [
    'layak kredit',
    'pasti disetujui',
    'jaminan pinjaman',
  ];

  static const List<String> _monthNamesId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String formatDateId(DateTime dt) {
    final month = _monthNamesId[(dt.month - 1).clamp(0, 11)];
    return '${dt.day} $month ${dt.year}';
  }

  static String buildFileName({
    required String businessName,
    required String periodId,
  }) {
    final slug = businessName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeBusiness = slug.isEmpty ? 'usaha' : slug;
    final safePeriod = periodId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    return 'Laporan_BussnApp_${safeBusiness}_$safePeriod.pdf';
  }

  static String scoreCategoryLabel(int score) {
    if (score >= 80) return 'Siap Berkembang';
    if (score >= 60) return 'Cukup Siap';
    if (score >= 40) return 'Perlu Perbaikan';
    return 'Belum Siap';
  }

  static String confidenceLevelLabel(ConfidenceLevel level) {
    switch (level) {
      case ConfidenceLevel.rendah:
        return 'Rendah';
      case ConfidenceLevel.sedang:
        return 'Sedang';
      case ConfidenceLevel.tinggi:
        return 'Tinggi';
    }
  }

  /// Menghasilkan salinan teks datar dari isi PDF untuk audit kata terlarang & pengujian.
  static String buildAuditText(BankReadyPdfPayload payload) {
    final buf = StringBuffer()
      ..writeln('BussnApp — Ringkasan Laporan Usaha Siap-Bank')
      ..writeln('Usaha: ${payload.businessName}')
      ..writeln('Pemilik: ${payload.ownerName}')
      ..writeln('Kategori: ${payload.businessCategory}')
      ..writeln('Status NIB: ${payload.nibStatus}')
      ..writeln('Rekening Usaha: ${payload.separationStatus}')
      ..writeln('Periode: ${payload.report.label} (${payload.report.dateRange})')
      ..writeln('Tanggal Cetak: ${formatDateId(payload.generatedAt)}')
      ..writeln('Asumsi HPP: ${payload.report.hppMethodLabel}')
      ..writeln(
        'Skor Kesiapan Usaha: ${payload.diagnosis.score}/100 '
        '(${scoreCategoryLabel(payload.diagnosis.score)})',
      )
      ..writeln(
        'Tingkat Keyakinan: ${confidenceLevelLabel(payload.diagnosis.confidence.level)} '
        '— ${payload.diagnosis.confidence.shortReason} '
        '(${payload.diagnosis.dataDays} hari data)',
      );

    if (payload.insufficientDataLabel != null) {
      buf.writeln('Peringatan Data: ${payload.insufficientDataLabel}');
    }

    buf.writeln('1. Laba Rugi');
    for (final line in payload.report.profitLossLines) {
      buf.writeln('${line.label}: ${line.amountText}');
    }

    buf.writeln('2. Arus Kas');
    for (final line in payload.report.cashFlowLines) {
      buf.writeln('${line.label}: ${line.amountText}');
    }

    buf.writeln('3. Neraca Sederhana');
    for (final line in payload.report.balanceSheetLines) {
      buf.writeln('${line.label}: ${line.amountText}');
    }

    buf.writeln(payload.disclaimerText);
    return buf.toString();
  }

  /// Memastikan tidak ada kata terlarang PRD di seluruh konten dokumen PDF.
  static void assertCompliance(BankReadyPdfPayload payload) {
    final text = buildAuditText(payload).toLowerCase();
    for (final term in forbiddenTerms) {
      if (text.contains(term)) {
        throw StateError('Konten PDF melanggar aturan kata terlarang: "$term".');
      }
    }
    if (!text.contains(payload.disclaimerText.toLowerCase())) {
      throw StateError('Konten PDF wajib memuat kalimat disclaimer resmi.');
    }
  }

  /// Mengubah karakter tipografi Unicode (•, –, —) ke ASCII agar rapi dan
  /// bebas warning pada font standar PDF (Helvetica).
  static String _pdfSafe(String input) => input
      .replaceAll('•', '|')
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('‘', "'")
      .replaceAll('’', "'");

  /// Membangun dokumen PDF A4 asli dalam bentuk bytes (`Uint8List`).
  static Future<Uint8List> build(BankReadyPdfPayload payload) async {
    assertCompliance(payload);

    final doc = pw.Document(
      title: _pdfSafe(
        'Laporan Usaha ${payload.businessName} (${payload.report.label})',
      ),
      author: 'BussnApp',
      subject: 'Ringkasan Laporan Keuangan & Skor Kesiapan Usaha',
    );

    final gold = PdfColor.fromInt(0xFFE5A620);
    final goldSoft = PdfColor.fromInt(0xFFFFF5D9);
    final darkInk = PdfColor.fromInt(0xFF1F2421);
    final mutedInk = PdfColor.fromInt(0xFF5A625E);
    final hairline = PdfColor.fromInt(0xFFE5DFD3);
    final warmBg = PdfColor.fromInt(0xFFFDFBF6);
    final warnBg = PdfColor.fromInt(0xFFFFF3CD);
    final warnBorder = PdfColor.fromInt(0xFFD99A1E);
    final greenInk = PdfColor.fromInt(0xFF1F7A1D);
    final redInk = PdfColor.fromInt(0xFFB42318);

    final printedDate = formatDateId(payload.generatedAt);
    final scoreCategory = scoreCategoryLabel(payload.diagnosis.score);
    final confidenceLabel = confidenceLevelLabel(
      payload.diagnosis.confidence.level,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 36),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: hairline, width: 0.8)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  _pdfSafe(payload.disclaimerText),
                  style: pw.TextStyle(fontSize: 8, color: mutedInk),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Text(
                'Hal ${context.pageNumber} / ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: mutedInk),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Kop dokumen dengan garis aksen emas
          pw.Container(height: 5, color: gold),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BUSSNAPP',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: gold,
                        letterSpacing: 1.4,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Ringkasan Laporan Keuangan Usaha',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: darkInk,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _pdfSafe(
                        '${payload.businessName} | Pemilik: ${payload.ownerName}',
                      ),
                      style: pw.TextStyle(fontSize: 10, color: mutedInk),
                    ),
                  ],
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: pw.BoxDecoration(
                  color: goldSoft,
                  borderRadius: pw.BorderRadius.circular(12),
                  border: pw.Border.all(color: gold, width: 0.8),
                ),
                child: pw.Text(
                  _pdfSafe('Periode ${payload.report.label}'),
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: darkInk,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),

          // Identitas usaha & tanggal cetak
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: warmBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: hairline),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _metaRow('Jenis Usaha', _pdfSafe(payload.businessCategory), darkInk, mutedInk),
                _metaRow('Rentang Periode', _pdfSafe(payload.report.dateRange), darkInk, mutedInk),
                _metaRow('Tanggal Cetak', _pdfSafe(printedDate), darkInk, mutedInk),
                _metaRow('Status NIB', _pdfSafe(payload.nibStatus), darkInk, mutedInk),
                _metaRow('Pemisahan Rekening', _pdfSafe(payload.separationStatus), darkInk, mutedInk),
                _metaRow('Asumsi Metode HPP', _pdfSafe(payload.report.hppMethodLabel), darkInk, mutedInk),
              ],
            ),
          ),

          // Banner peringatan bila data < 30 hari (PRD D-05)
          if (payload.insufficientDataLabel != null) ...[
            pw.SizedBox(height: 10),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: pw.BoxDecoration(
                color: warnBg,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: warnBorder),
              ),
              child: pw.Text(
                _pdfSafe(
                  'Catatan Kelengkapan: ${payload.insufficientDataLabel}. '
                  'Laporan tetap dapat dipakai sebagai gambaran awal; lengkapi catatan hingga minimal 30 hari agar lebih akurat.',
                ),
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: darkInk,
                ),
              ),
            ),
          ],

          pw.SizedBox(height: 14),

          // Ringkasan Skor Kesiapan & Tingkat Keyakinan
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: goldSoft,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: gold, width: 0.9),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Skor Kesiapan Usaha',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: darkInk,
                      ),
                    ),
                    pw.Text(
                      _pdfSafe('${payload.diagnosis.score}/100 | $scoreCategory'),
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: darkInk,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  _pdfSafe(
                    'Tingkat Keyakinan: $confidenceLabel - '
                    '${payload.diagnosis.confidence.shortReason} '
                    '(${payload.diagnosis.dataDays} hari data)',
                  ),
                  style: pw.TextStyle(fontSize: 9, color: mutedInk),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 16),

          // 1. Laba Rugi
          _sectionTitle('1. Laporan Laba Rugi', darkInk, gold),
          pw.SizedBox(height: 6),
          _ledgerTable(
            payload.report.profitLossLines,
            darkInk: darkInk,
            mutedInk: mutedInk,
            hairline: hairline,
            warmBg: warmBg,
            greenInk: greenInk,
            redInk: redInk,
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _pdfSafe(
              'Metode HPP: ${payload.report.hppMethodLabel}. Hanya transaksi bertag usaha yang dihitung.',
            ),
            style: pw.TextStyle(fontSize: 8.5, color: mutedInk),
          ),

          pw.SizedBox(height: 14),

          // 2. Arus Kas
          _sectionTitle('2. Laporan Arus Kas', darkInk, gold),
          pw.SizedBox(height: 6),
          _ledgerTable(
            payload.report.cashFlowLines,
            darkInk: darkInk,
            mutedInk: mutedInk,
            hairline: hairline,
            warmBg: warmBg,
            greenInk: greenInk,
            redInk: redInk,
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _pdfSafe('Ringkasan kas: ${payload.report.netCashDelta}.'),
            style: pw.TextStyle(fontSize: 8.5, color: mutedInk),
          ),

          pw.SizedBox(height: 14),

          // 3. Neraca Sederhana
          _sectionTitle('3. Neraca Sederhana', darkInk, gold),
          pw.SizedBox(height: 6),
          _ledgerTable(
            payload.report.balanceSheetLines,
            darkInk: darkInk,
            mutedInk: mutedInk,
            hairline: hairline,
            warmBg: warmBg,
            greenInk: greenInk,
            redInk: redInk,
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _pdfSafe(payload.report.balanceCheckText),
            style: pw.TextStyle(fontSize: 8.5, color: mutedInk),
          ),

          pw.SizedBox(height: 16),

          // Disclaimer batas klaim wajib (PRD Aturan Emas #2 & D-05)
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: warmBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: hairline),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Peringatan Batas Klaim',
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                    color: darkInk,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  _pdfSafe(payload.disclaimerText),
                  style: pw.TextStyle(fontSize: 9, color: mutedInk),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _metaRow(
    String label,
    String value,
    PdfColor darkInk,
    PdfColor mutedInk,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8.5, color: mutedInk),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: darkInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionTitle(
    String title,
    PdfColor darkInk,
    PdfColor accent,
  ) {
    return pw.Row(
      children: [
        pw.Container(width: 4, height: 13, color: accent),
        pw.SizedBox(width: 6),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight: pw.FontWeight.bold,
            color: darkInk,
          ),
        ),
      ],
    );
  }

  static pw.Widget _ledgerTable(
    List<ReportLineSample> lines, {
    required PdfColor darkInk,
    required PdfColor mutedInk,
    required PdfColor hairline,
    required PdfColor warmBg,
    required PdfColor greenInk,
    required PdfColor redInk,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: hairline, width: 0.8),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        children: [
          for (int i = 0; i < lines.length; i++)
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: pw.BoxDecoration(
                color: lines[i].isTotal ? warmBg : null,
                border: i < lines.length - 1
                    ? pw.Border(
                        bottom: pw.BorderSide(color: hairline, width: 0.6),
                      )
                    : null,
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      _pdfSafe(lines[i].label),
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: lines[i].isTotal
                            ? pw.FontWeight.bold
                            : pw.FontWeight.normal,
                        color: lines[i].isTotal ? darkInk : mutedInk,
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Text(
                    _pdfSafe(lines[i].amountText),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: lines[i].isTotal
                          ? pw.FontWeight.bold
                          : pw.FontWeight.normal,
                      color: lines[i].isPositive
                          ? greenInk
                          : lines[i].isNegative
                              ? redInk
                              : darkInk,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
