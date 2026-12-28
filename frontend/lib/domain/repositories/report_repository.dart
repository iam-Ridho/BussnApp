import '../../data/dummy.dart';
import '../models/app_models.dart';

/// Antarmuka repository laporan keuangan (Laba Rugi, Arus Kas, Neraca) & PDF.
abstract interface class ReportRepository {
  Future<List<ReportPeriodSample>> getAllPeriods();

  Future<ReportPeriodSample> getReport(String periodId);

  Future<ReportPeriodSample> fetchPeriodRange({
    required DateTime from,
    required DateTime to,
    String trendRange = '30d',
    String? label,
  });

  Future<PdfExportOutcome> exportPdf(String periodId);
}
