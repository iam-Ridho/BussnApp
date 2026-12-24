import '../../data/dummy.dart';
import '../models/app_models.dart';

/// Antarmuka repository transaksi, rekap harian, dan impor mutasi CSV.
abstract interface class TransactionRepository {
  Future<List<AppTransaction>> getTransactions();

  Future<AppTransaction> addTransaction(AppTransaction tx);

  Future<AppTransaction> updateTransaction(AppTransaction tx);

  Future<void> deleteTransaction(String id);

  Future<void> restoreTransaction(AppTransaction tx, int index);

  Future<int> bulkUpdateTag(Set<String> ids, String tag);

  Future<int> getTodaySalesTotal();

  Future<DailyRecapSummary> previewDailyRecap(int enteredTotal);

  Future<AppTransaction> saveDailyRecap({
    required int enteredTotal,
    required String dayLabel,
    required String channel,
    required String note,
  });

  Future<List<CsvRowSample>> previewCsvImport();

  Future<int> commitCsvImport();
}
