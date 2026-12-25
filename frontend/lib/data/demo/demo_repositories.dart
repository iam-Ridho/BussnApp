import '../../core/pdf/bank_ready_pdf_builder.dart';
import '../../domain/models/app_models.dart';
import '../../domain/repositories/ai_chat_repository.dart';
import '../../domain/repositories/auth_profile_repository.dart';
import '../../domain/repositories/catalog_stock_repository.dart';
import '../../domain/repositories/diagnosis_repository.dart';
import '../../domain/repositories/receipt_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../dummy.dart';
import 'demo_local_store.dart';
import 'demo_scenarios.dart';

/// Implementasi demo AuthProfileRepository (tanpa server, tersimpan lokal).
class DemoAuthProfileRepository implements AuthProfileRepository {
  DemoAuthProfileRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<AuthStateData> loadAuth() async {
    await _store.hydrate();
    return _store.auth;
  }

  @override
  Future<AuthActionResult> login({
    required String email,
    required String password,
  }) async {
    await _store.hydrate();
    if (_store.auth.isLocked) {
      return const AuthActionResult(
        success: false,
        locked: true,
        errorMessage: 'Akun terkunci sementara selama 15 menit.',
      );
    }

    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return const AuthActionResult(
        success: false,
        errorMessage: 'Masukkan alamat email yang valid (contoh: nama@gmail.com).',
      );
    }
    if (password.length < 8) {
      final attempts = _store.auth.failedAttempts + 1;
      final locked = attempts >= 5;
      _store.auth = _store.auth.copyWith(
        failedAttempts: attempts,
        isLocked: locked,
      );
      await _store.persist();
      return AuthActionResult(
        success: false,
        locked: locked,
        errorMessage: locked
            ? 'Terlalu banyak percobaan salah. Akun terkunci sementara.'
            : 'Kata sandi minimal 8 karakter.',
      );
    }

    // DEMO: diganti server (autentikasi demo menerima akun terdaftar / kredensial valid)
    _store.auth = _store.auth.copyWith(
      email: cleanEmail,
      password: password,
      isLoggedIn: true,
      failedAttempts: 0,
      isLocked: false,
    );
    await _store.persist();
    return AuthActionResult(
      success: true,
      needsSetup: !_store.auth.hasCompletedSetup,
    );
  }

  @override
  Future<AuthActionResult> register({
    required String name,
    required String email,
    required String password,
    required bool aiConsent,
  }) async {
    await _store.hydrate();
    final cleanName = name.trim();
    final cleanEmail = email.trim();

    if (cleanName.isEmpty) {
      return const AuthActionResult(
        success: false,
        errorMessage: 'Isi nama lengkap pemilik usaha dulu ya.',
      );
    }
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return const AuthActionResult(
        success: false,
        errorMessage: 'Format email belum benar (contoh: nama@gmail.com).',
      );
    }
    if (password.length < 8) {
      return const AuthActionResult(
        success: false,
        errorMessage: 'Kata sandi minimal 8 karakter.',
      );
    }

    _store.auth = AuthStateData(
      name: cleanName,
      email: cleanEmail,
      password: password,
      isLoggedIn: true,
      hasCompletedSetup: false,
      failedAttempts: 0,
      isLocked: false,
    );
    _store.preferences = _store.preferences.copyWith(
      aiConsentEnabled: aiConsent,
    );
    await _store.persist();
    return const AuthActionResult(success: true, needsSetup: true);
  }

  @override
  Future<void> logout() async {
    await _store.hydrate();
    _store.auth = _store.auth.copyWith(isLoggedIn: false);
    await _store.persist();
  }

  @override
  Future<void> deleteAccount() async {
    await _store.hydrate();
    await _store.resetToDefault(keepLoggedIn: false);
  }

  @override
  Future<BusinessProfileData> loadProfile() async {
    await _store.hydrate();
    return _store.profile;
  }

  @override
  Future<BusinessProfileData> saveProfile(
    BusinessProfileData profile, {
    bool markSetupComplete = true,
  }) async {
    await _store.hydrate();
    _store.profile = profile;
    if (markSetupComplete) {
      _store.auth = _store.auth.copyWith(
        isLoggedIn: true,
        hasCompletedSetup: true,
      );
    }
    await _store.persist();
    return _store.profile;
  }

  @override
  Future<AppPreferencesData> loadPreferences() async {
    await _store.hydrate();
    return _store.preferences;
  }

  @override
  Future<AppPreferencesData> setAiConsent(bool enabled) async {
    await _store.hydrate();
    _store.preferences = _store.preferences.copyWith(aiConsentEnabled: enabled);
    await _store.persist();
    return _store.preferences;
  }

  @override
  Future<AppPreferencesData> setReduceMotion(bool enabled) async {
    await _store.hydrate();
    _store.preferences = _store.preferences.copyWith(reduceMotion: enabled);
    await _store.persist();
    return _store.preferences;
  }

  @override
  Future<AppPreferencesData> setOfflinePreview(bool enabled) async {
    await _store.hydrate();
    _store.preferences = _store.preferences.copyWith(offlinePreview: enabled);
    await _store.persist();
    return _store.preferences;
  }

  @override
  Future<AppPreferencesData> setScenario(DemoScenario scenario) async {
    await _store.hydrate();
    _store.preferences = _store.preferences.copyWith(scenario: scenario);
    await _store.persist();
    return _store.preferences;
  }

  @override
  Future<AppPreferencesData> toggleDayOneStep(int stepIndex) async {
    await _store.hydrate();
    final next = List<int>.from(_store.preferences.completedDayOneSteps);
    if (next.contains(stepIndex)) {
      next.remove(stepIndex);
    } else {
      next.add(stepIndex);
    }
    _store.preferences =
        _store.preferences.copyWith(completedDayOneSteps: next);
    await _store.persist();
    return _store.preferences;
  }

  @override
  Future<void> resetDemoData() async {
    await _store.resetToDefault(keepLoggedIn: true);
  }
}

/// Implementasi demo TransactionRepository.
class DemoTransactionRepository implements TransactionRepository {
  DemoTransactionRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<List<AppTransaction>> getTransactions() async {
    await _store.hydrate();
    return List<AppTransaction>.unmodifiable(_store.transactions);
  }

  @override
  Future<AppTransaction> addTransaction(AppTransaction tx) async {
    await _store.hydrate();
    _store.transactions = [tx, ..._store.transactions];
    await _store.persist();
    return tx;
  }

  @override
  Future<AppTransaction> updateTransaction(AppTransaction tx) async {
    await _store.hydrate();
    _store.transactions = _store.transactions
        .map((item) => item.id == tx.id ? tx : item)
        .toList();
    await _store.persist();
    return tx;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _store.hydrate();
    _store.transactions =
        _store.transactions.where((item) => item.id != id).toList();
    await _store.persist();
  }

  @override
  Future<void> restoreTransaction(AppTransaction tx, int index) async {
    await _store.hydrate();
    final copy = List<AppTransaction>.from(_store.transactions);
    final safeIdx = index.clamp(0, copy.length);
    copy.insert(safeIdx, tx);
    _store.transactions = copy;
    await _store.persist();
  }

  @override
  Future<int> bulkUpdateTag(Set<String> ids, String tag) async {
    await _store.hydrate();
    int updated = 0;
    _store.transactions = _store.transactions.map((item) {
      if (ids.contains(item.id)) {
        updated++;
        return item.copyWith(tag: tag);
      }
      return item;
    }).toList();
    await _store.persist();
    return updated;
  }

  @override
  Future<int> getTodaySalesTotal() async {
    await _store.hydrate();
    // DEMO: diganti server
    return _store.computeTodaySalesTotal();
  }

  @override
  Future<DailyRecapSummary> previewDailyRecap(int enteredTotal) async {
    await _store.hydrate();
    // DEMO: diganti server (hitung selisih positif anti-ganda terhadap omzet hari ini)
    final recorded = _store.computeTodaySalesTotal();
    final diff = enteredTotal > recorded ? (enteredTotal - recorded) : 0;
    return DailyRecapSummary(recordedToday: recorded, diffToAdd: diff);
  }

  @override
  Future<AppTransaction> saveDailyRecap({
    required int enteredTotal,
    required String dayLabel,
    required String channel,
    required String note,
  }) async {
    await _store.hydrate();
    // DEMO: diganti server
    final summary = await previewDailyRecap(enteredTotal);
    final addedAmount = summary.diffToAdd > 0 ? summary.diffToAdd : enteredTotal;
    final tx = AppTransaction(
      id: 'tx_recap_${DateTime.now().microsecondsSinceEpoch}',
      title: note.trim().isEmpty ? 'Rekap Harian ($channel)' : note.trim(),
      subtitle: 'Rekap Harian • $channel',
      dateText: '$dayLabel • Rekap',
      amount: addedAmount,
      isIncome: true,
      categoryCode: 'penjualan',
      tag: 'usaha',
      sourceLabel: 'Rekap Harian',
      isToday: dayLabel.toLowerCase().contains('hari ini'),
    );
    return addTransaction(tx);
  }

  @override
  Future<List<CsvRowSample>> previewCsvImport() async {
    await _store.hydrate();
    return BussnDummyData3B.csvRows;
  }

  @override
  Future<int> commitCsvImport() async {
    await _store.hydrate();
    // Tiruan proses impor CSV dengan jeda singkat
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final toAdd = BussnDummyData3B.csvRows
        .where((r) => r.status == CsvRowStatus.belumTercatat)
        .toList();

    int added = 0;
    final existingIds = _store.transactions.map((e) => e.id).toSet();
    final fresh = <AppTransaction>[];
    for (int i = 0; i < toAdd.length; i++) {
      final row = toAdd[i];
      final id = 'tx_csv_import_${i + 1}';
      if (existingIds.contains(id)) continue;
      fresh.add(
        AppTransaction(
          id: id,
          title: row.description,
          subtitle: 'Impor Mutasi CSV',
          dateText: row.dateText,
          amount: parseRupiah(row.amountText),
          isIncome: row.isCredit,
          categoryCode: row.isCredit ? 'penjualan' : 'bahan_baku',
          tag: 'belum_ditag',
          sourceLabel: 'Impor CSV',
          isToday: row.dateText.contains('24 Des'),
        ),
      );
      added++;
    }
    if (fresh.isNotEmpty) {
      _store.transactions = [...fresh, ..._store.transactions];
    }
    _store.csvImported = true;
    await _store.persist();
    return added == 0 ? toAdd.length : added;
  }
}

/// Implementasi demo ReceiptRepository: OCR tiruan + simpan transaksi & tambah stok!
class DemoReceiptRepository implements ReceiptRepository {
  DemoReceiptRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<ReceiptOcrResult> scanReceipt({bool blurry = false}) async {
    await _store.hydrate();
    // Tiruan proses OCR struk dengan jeda singkat
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final sample = BussnDummy.receiptSample;
    return ReceiptOcrResult(
      storeName: sample.storeName,
      dateText: '24 Desember 2026',
      totalAmount: parseRupiah(sample.totalText),
      receiptCode: sample.receiptCode,
      paymentMethod: sample.paymentMethod,
      items: sample.items,
      storeRagu: false,
      dateRagu: true,
      totalRagu: true,
      isBlurry: blurry,
    );
  }

  @override
  Future<ReceiptSaveOutcome> confirmAndSaveReceipt({
    required String storeName,
    required String dateText,
    required int totalAmount,
    required String categoryCode,
    required String categoryName,
    required String tag,
    required List<ReceiptLine> items,
  }) async {
    await _store.hydrate();
    final tx = AppTransaction(
      id: 'tx_receipt_${DateTime.now().microsecondsSinceEpoch}',
      title: storeName.trim().isEmpty
          ? BussnDummy.receiptSample.storeName
          : storeName.trim(),
      subtitle: '$categoryName • Foto Struk',
      dateText: dateText.trim().isEmpty ? 'Hari ini' : dateText.trim(),
      amount: totalAmount > 0
          ? totalAmount
          : parseRupiah(BussnDummy.receiptSample.totalText),
      isIncome: false,
      categoryCode: categoryCode,
      tag: tag,
      sourceLabel: 'Foto Struk',
      isToday: true,
    );

    _store.transactions = [tx, ..._store.transactions];

    // DEMO: diganti server (tambah stok bahan yang cocok dari item struk belanja)
    final updatedNames = <String>[];
    final nextStock = <StockItemData>[];
    for (final stock in _store.stockItems) {
      double delta = 0;
      final lowerStock = stock.name.toLowerCase();
      for (final line in items) {
        final lowerLine = line.name.toLowerCase();
        final qtyNum = _parseLeadingQty(line.qty);
        if ((lowerStock.contains('susu') && lowerLine.contains('susu')) ||
            (lowerStock.contains('cup') && lowerLine.contains('cup')) ||
            (lowerStock.contains('gula pasir') &&
                lowerLine.contains('gula pasir')) ||
            (lowerStock.contains('es batu') && lowerLine.contains('es batu'))) {
          delta += lowerStock.contains('cup') ? qtyNum * 50 : qtyNum;
        }
      }
      if (delta > 0) {
        updatedNames.add(stock.name);
        nextStock.add(stock.copyWith(quantity: stock.quantity + delta));
      } else {
        nextStock.add(stock);
      }
    }
    _store.stockItems = nextStock;
    await _store.persist();

    final receipt = ReceiptSample(
      storeName: tx.title,
      dateTimeText: tx.dateText,
      receiptCode: BussnDummy.receiptSample.receiptCode,
      categoryTag: tag == 'pribadi' ? 'Pribadi' : 'Usaha',
      items: items,
      totalText: formatRupiah(tx.amount),
      paymentMethod: BussnDummy.receiptSample.paymentMethod,
    );

    return ReceiptSaveOutcome(
      transaction: tx,
      receipt: receipt,
      updatedStockNames: updatedNames,
    );
  }

  double _parseLeadingQty(String raw) {
    final m = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(raw);
    if (m == null) return 1;
    return double.tryParse(m.group(1)!.replaceAll(',', '.')) ?? 1;
  }
}

/// Implementasi demo CatalogStockRepository.
class DemoCatalogStockRepository implements CatalogStockRepository {
  DemoCatalogStockRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<List<ProductItemData>> getProducts() async {
    await _store.hydrate();
    return List<ProductItemData>.unmodifiable(_store.products);
  }

  @override
  Future<ProductItemData?> getProductById(String id) async {
    await _store.hydrate();
    for (final p in _store.products) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<ProductItemData> saveProduct(ProductItemData product) async {
    await _store.hydrate();
    final idx = _store.products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      final updated = List<ProductItemData>.from(_store.products);
      updated[idx] = product;
      _store.products = updated;
    } else {
      _store.products = [product, ..._store.products];
    }
    await _store.persist();
    return product;
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _store.hydrate();
    _store.products = _store.products.where((p) => p.id != id).toList();
    await _store.persist();
  }

  @override
  Future<List<StockItemData>> getStockItems() async {
    await _store.hydrate();
    return List<StockItemData>.unmodifiable(_store.stockItems);
  }

  @override
  Future<StockItemData> adjustStock(
    String itemId,
    double deltaQty, {
    String reason = 'adjust',
  }) async {
    await _store.hydrate();
    StockItemData? updated;
    _store.stockItems = _store.stockItems.map((item) {
      if (item.id == itemId) {
        updated = item.copyWith(quantity: item.quantity + deltaQty);
        return updated!;
      }
      return item;
    }).toList();
    await _store.persist();
    return updated ?? _store.stockItems.first;
  }
}

/// Implementasi demo ReportRepository (Laba Rugi, Arus Kas, Neraca & PDF tiruan).
class DemoReportRepository implements ReportRepository {
  DemoReportRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<List<ReportPeriodSample>> getAllPeriods() async {
    await _store.hydrate();
    return [
      for (final p in BussnDummyData4A.periods) _buildDynamicPeriod(p),
    ];
  }

  @override
  Future<ReportPeriodSample> getReport(String periodId) async {
    await _store.hydrate();
    final base = BussnDummyData4A.periods.firstWhere(
      (p) => p.id == periodId,
      orElse: () => BussnDummyData4A.periods.first,
    );
    return _buildDynamicPeriod(base);
  }

  @override
  Future<ReportPeriodSample> getCustomRangeReport(
    DateTime start,
    DateTime end,
  ) async {
    await _store.hydrate();
    final safeStart = start.isAfter(end) ? end : start;
    final safeEnd = start.isAfter(end) ? start : end;
    final days = safeEnd.difference(safeStart).inDays + 1;
    final granularity = reportGranularityForDays(days);

    // DEMO: diganti server — memilih basis terdekat & memberi label rentang bebas
    final baseId = days <= 10
        ? '7hari'
        : days <= 45
            ? '30hari'
            : days <= 100
                ? '3bulan'
                : days <= 200
                    ? '6bulan'
                    : '1tahun';
    final base = await getReport(baseId);
    final rangeLabel =
        '${BankReadyPdfBuilder.formatDateId(safeStart)} – ${BankReadyPdfBuilder.formatDateId(safeEnd)}';

    return ReportPeriodSample(
      id: 'custom',
      label: 'Rentang bebas',
      dateRange: '$rangeLabel ($days hari)',
      netProfitText: base.netProfitText,
      netProfitDelta: base.netProfitDelta,
      netCashText: base.netCashText,
      netCashDelta: base.netCashDelta,
      totalAssetsText: base.totalAssetsText,
      balanceCheckText: base.balanceCheckText,
      chartTitle: 'Tren Rentang Bebas ($granularity)',
      chartUnit: base.chartUnit,
      chartMaxY: base.chartMaxY,
      bars: base.bars,
      profitLossLines: base.profitLossLines,
      cashFlowLines: base.cashFlowLines,
      balanceSheetLines: base.balanceSheetLines,
      hppMethodLabel: base.hppMethodLabel,
      grossMarginText: base.grossMarginText,
      netMarginText: base.netMarginText,
      runwayText: base.runwayText,
      runwayNote: base.runwayNote,
      granularityLabel: granularity,
      expenseBars: base.expenseBars,
      marginBars: base.marginBars,
    );
  }

  // DEMO: diganti server (menambahkan transaksi baru pada periode aktif Des 2026 & 3 Bulan)
  ReportPeriodSample _buildDynamicPeriod(ReportPeriodSample base) {
    if (base.id != 'des2026' && base.id != '3bulan') {
      return base;
    }

    final addedIncome = _store.computeAddedBusinessIncome();
    final addedExpense = _store.computeAddedBusinessExpense();
    final addedPrivate = _store.computeAddedPrivateExpense();

    if (addedIncome == 0 && addedExpense == 0 && addedPrivate == 0) {
      return base;
    }

    final baseRevenue = parseRupiah(base.profitLossLines.first.amountText);
    final baseHpp = parseRupiah(base.profitLossLines[1].amountText);
    final baseNetProfit = parseRupiah(base.netProfitText);
    final baseNetCash = parseRupiah(base.netCashText);
    final baseAssets = parseRupiah(base.totalAssetsText);

    final newRevenue = baseRevenue + addedIncome;
    final newHpp = baseHpp + addedExpense;
    final newGross = newRevenue - newHpp;
    final newNetProfit = baseNetProfit + addedIncome - addedExpense;
    final newNetCash = baseNetCash + addedIncome - addedExpense - addedPrivate;
    final newEndCash = 8420000 + addedIncome - addedExpense - addedPrivate;
    final newAssets = baseAssets + addedIncome - addedExpense - addedPrivate;

    final updatedPl = base.id == 'des2026'
        ? [
            ReportLineSample(
              label: 'Pendapatan Penjualan',
              amountText: formatRupiah(newRevenue),
              isPositive: true,
            ),
            ReportLineSample(
              label: 'Harga Pokok Penjualan (HPP)',
              amountText: '-${formatRupiah(newHpp)}',
              isNegative: true,
            ),
            ReportLineSample(
              label: 'Laba Kotor',
              amountText: formatRupiah(newGross),
              isTotal: true,
            ),
            ...base.profitLossLines.sublist(3, base.profitLossLines.length - 1),
            ReportLineSample(
              label: 'Laba Bersih Usaha',
              amountText: formatRupiah(newNetProfit),
              isTotal: true,
              isPositive: newNetProfit >= 0,
              isNegative: newNetProfit < 0,
            ),
          ]
        : [
            ReportLineSample(
              label: 'Pendapatan Penjualan',
              amountText: formatRupiah(newRevenue),
              isPositive: true,
            ),
            ReportLineSample(
              label: 'Harga Pokok Penjualan (HPP)',
              amountText: '-${formatRupiah(newHpp)}',
              isNegative: true,
            ),
            ReportLineSample(
              label: 'Laba Kotor',
              amountText: formatRupiah(newGross),
              isTotal: true,
            ),
            base.profitLossLines[3],
            ReportLineSample(
              label: 'Laba Bersih Usaha (3 Bulan)',
              amountText: formatRupiah(newNetProfit),
              isTotal: true,
              isPositive: newNetProfit >= 0,
              isNegative: newNetProfit < 0,
            ),
          ];

    final updatedCf = [
      ...base.cashFlowLines.sublist(0, base.cashFlowLines.length - 1),
      if (addedIncome > 0)
        ReportLineSample(
          label: 'Tambahan Masuk (Catatan Baru)',
          amountText: '+${formatRupiah(addedIncome)}',
          isPositive: true,
        ),
      if (addedExpense + addedPrivate > 0)
        ReportLineSample(
          label: 'Tambahan Keluar (Catatan Baru)',
          amountText: '-${formatRupiah(addedExpense + addedPrivate)}',
          isNegative: true,
        ),
      ReportLineSample(
        label: base.cashFlowLines.last.label,
        amountText: formatRupiah(newEndCash),
        isTotal: true,
        isPositive: newEndCash >= 0,
        isNegative: newEndCash < 0,
      ),
    ];

    final updatedBs = [
      ReportLineSample(
        label: base.balanceSheetLines.first.label,
        amountText: formatRupiah(
          base.id == 'des2026' ? newEndCash : 11950000 + addedIncome - addedExpense - addedPrivate,
        ),
      ),
      ...base.balanceSheetLines.sublist(1, base.balanceSheetLines.length - 1).map((line) {
        if (line.label == 'Total Aset') {
          return ReportLineSample(
            label: 'Total Aset',
            amountText: formatRupiah(newAssets),
            isTotal: true,
          );
        }
        if (line.label == 'Laba Ditahan Periode Ini') {
          return ReportLineSample(
            label: 'Laba Ditahan Periode Ini',
            amountText: formatRupiah(newNetProfit),
          );
        }
        return line;
      }),
      ReportLineSample(
        label: 'Total Kewajiban & Modal',
        amountText: formatRupiah(newAssets),
        isTotal: true,
        isPositive: true,
      ),
    ];

    final lastBar = base.bars.last;
    final bumpedValue = (lastBar.value + (addedIncome / 500000)).clamp(0.0, base.chartMaxY);
    final updatedBars = [
      ...base.bars.sublist(0, base.bars.length - 1),
      TrendBarSample(lastBar.day, bumpedValue),
    ];

    return ReportPeriodSample(
      id: base.id,
      label: base.label,
      dateRange: base.dateRange,
      netProfitText: formatRupiah(newNetProfit),
      netProfitDelta:
          'Diperbarui otomatis (+${formatRupiah(addedIncome)} masuk)',
      netCashText: formatRupiah(newNetCash),
      netCashDelta: 'Saldo akhir kas ${formatRupiah(newEndCash)}',
      totalAssetsText: formatRupiah(newAssets),
      balanceCheckText: base.balanceCheckText,
      chartTitle: base.chartTitle,
      chartUnit: base.chartUnit,
      chartMaxY: base.chartMaxY,
      bars: updatedBars,
      profitLossLines: updatedPl,
      cashFlowLines: updatedCf,
      balanceSheetLines: updatedBs,
      hppMethodLabel: base.hppMethodLabel,
      grossMarginText: base.grossMarginText,
      netMarginText: base.netMarginText,
      runwayText: base.runwayText,
      runwayNote: base.runwayNote,
      granularityLabel: base.granularityLabel,
      expenseBars: base.expenseBars,
      marginBars: base.marginBars,
    );
  }

  @override
  Future<PdfExportOutcome> exportPdf(String periodId) async {
    await _store.hydrate();
    final stopwatch = Stopwatch()..start();
    final period = await getReport(periodId);
    final diagnosis = DemoScenarios.forScenario(_store.preferences.scenario);
    final now = DateTime.now();

    final payload = BankReadyPdfPayload(
      ownerName: _store.auth.name,
      businessName: _store.profile.businessName,
      businessCategory: _store.profile.category,
      nibStatus: _store.profile.nibStatus,
      separationStatus: _store.profile.separationStatus,
      report: period,
      diagnosis: diagnosis,
      generatedAt: now,
      disclaimerText: BussnDummy.disclaimerText,
    );

    final pdfBytes = await BankReadyPdfBuilder.build(payload);
    stopwatch.stop();

    final fileName = BankReadyPdfBuilder.buildFileName(
      businessName: _store.profile.businessName,
      periodId: period.id,
    );

    return PdfExportOutcome(
      fileName: fileName,
      periodLabel: period.label,
      generatedAtText: BankReadyPdfBuilder.formatDateId(now),
      pdfBytes: pdfBytes,
      sizeBytes: pdfBytes.lengthInBytes,
      durationMs: stopwatch.elapsedMilliseconds,
      hppMethodLabel: period.hppMethodLabel,
      dataDays: diagnosis.dataDays,
      insufficientDataLabel: payload.insufficientDataLabel,
    );
  }
}

/// Implementasi demo DiagnosisRepository (3 skenario tetap + Action Plan + Growth).
class DemoDiagnosisRepository implements DiagnosisRepository {
  DemoDiagnosisRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<DiagnosisScenarioSnapshot> getDiagnosis(DemoScenario scenario) async {
    await _store.hydrate();
    return DemoScenarios.forScenario(scenario);
  }

  @override
  Future<List<ActionPlanData>> getActionPlans() async {
    await _store.hydrate();
    return List<ActionPlanData>.unmodifiable(_store.actionPlans);
  }

  @override
  Future<ActionPlanData> addActionFromProblem(ProblemSample problem) async {
    await _store.hydrate();
    final existingIdx = _store.actionPlans.indexWhere(
      (a) => a.title.toLowerCase() == problem.title.toLowerCase(),
    );
    if (existingIdx >= 0) {
      return _store.actionPlans[existingIdx];
    }

    final created = ActionPlanData(
      id: 'act_prob_${DateTime.now().microsecondsSinceEpoch}',
      title: problem.title,
      targetDate: 'Target: 2 minggu (${problem.triggerText})',
      status: ActionStatus.belumMulai,
      isPriority: problem.severity == ProblemSeverity.tinggi,
      verifiedByData: false,
      iconKey: 'flag',
    );
    // PRD F-03: maksimal 5 kartu terurut prioritas
    final combined = [created, ..._store.actionPlans];
    _store.actionPlans =
        combined.length > 5 ? combined.sublist(0, 5) : combined;
    await _store.persist();
    return created;
  }

  @override
  Future<ActionPlanData> updateActionStatus(
    String id,
    ActionStatus nextStatus,
  ) async {
    await _store.hydrate();
    late ActionPlanData updatedItem;
    _store.actionPlans = _store.actionPlans.map((item) {
      if (item.id == id) {
        updatedItem = item.copyWith(
          status: nextStatus,
          verifiedByData:
              nextStatus == ActionStatus.selesai ? true : item.verifiedByData,
        );
        return updatedItem;
      }
      return item;
    }).toList();
    await _store.persist();
    return updatedItem;
  }

  @override
  Future<GrowthPlanData> getGrowthPlan() async {
    await _store.hydrate();
    return _store.growthPlan;
  }

  @override
  Future<GrowthPlanData> saveGrowthPlan(GrowthPlanData plan) async {
    await _store.hydrate();
    _store.growthPlan = plan;
    await _store.persist();
    return _store.growthPlan;
  }

  @override
  Future<CapitalProjectionResult> previewCapitalProjection({
    required String goalId,
    required int minInvestRp,
    required int maxInvestRp,
    required int workingCapitalMonths,
    bool isMarginThinOrDeclining = false,
  }) async {
    await _store.hydrate();
    // DEMO: diganti server (Rule Engine menghitung modal kerja 1–2 bulan + cadangan 10%)
    final safeMin = minInvestRp < 0 ? 0 : minInvestRp;
    final safeMax = maxInvestRp < safeMin ? safeMin : maxInvestRp;
    final months = workingCapitalMonths.clamp(1, 2);

    const monthlyExpenseRp = 3730000;
    const monthlyNetProfitRp = 4820000;
    final workingCapitalRp = monthlyExpenseRp * months;

    final rawMin = safeMin + workingCapitalRp;
    final rawMax = safeMax + workingCapitalRp;
    final bufferMin = (rawMin * 0.10).round();
    final bufferMax = (rawMax * 0.10).round();
    final totalMin = rawMin + bufferMin;
    final totalMax = rawMax + bufferMax;

    final String paybackText;
    final String? paybackWarning;
    if (isMarginThinOrDeclining || monthlyNetProfitRp <= 0) {
      paybackText = 'tidak dapat dihitung';
      paybackWarning =
          'Margin tipis atau tren omzet sedang turun — perbaiki margin terlebih dahulu.';
    } else {
      final minMonths = (totalMin / monthlyNetProfitRp).ceil();
      final maxMonths = (totalMax / monthlyNetProfitRp).ceil();
      paybackText = '$minMonths–$maxMonths bulan (estimasi rentang)';
      paybackWarning = null;
    }

    return CapitalProjectionResult(
      minTotalRp: totalMin,
      maxTotalRp: totalMax,
      rangeText: '${formatRupiah(totalMin)} – ${formatRupiah(totalMax)}',
      workingCapitalText:
          'Modal kerja $months bulan: ${formatRupiah(workingCapitalRp)}',
      reserveBufferText:
          'Cadangan risiko 10%: ${formatRupiah(bufferMin)} – ${formatRupiah(bufferMax)}',
      paybackText: paybackText,
      paybackWarning: paybackWarning,
      disclaimerText: 'Rentang ini perkiraan, bukan jaminan pembiayaan.',
    );
  }

  @override
  Future<void> markAnomaly(String anomalyId, AnomalyFeedback feedback) async {
    await _store.hydrate();
  }
}

/// Implementasi demo AiChatRepository (balasan tiruan dengan jeda singkat).
class DemoAiChatRepository implements AiChatRepository {
  DemoAiChatRepository(this._store);

  final DemoLocalStore _store;

  @override
  Future<List<ChatMessageData>> getMessages() async {
    await _store.hydrate();
    return List<ChatMessageData>.unmodifiable(_store.chatMessages);
  }

  @override
  Future<List<ChatMessageData>> sendMessage(
    String prompt, {
    required DemoScenario scenario,
  }) async {
    await _store.hydrate();
    final userMsg = ChatMessageData(isUser: true, text: prompt.trim());
    _store.chatMessages = [..._store.chatMessages, userMsg];
    await _store.persist();

    // Tiruan respons AI dengan jeda singkat
    await Future<void>.delayed(const Duration(milliseconds: 450));

    final canned = BussnDummyData4C.cannedReplies[prompt.trim()];
    final snap = DemoScenarios.forScenario(scenario);
    final reply = canned != null
        ? ChatMessageData(
            isUser: false,
            text: canned.text,
            actionLabel: canned.actionLabel,
            actionRoute: canned.actionRoute,
          )
        : ChatMessageData(
            isUser: false,
            text:
                'Pada skenario ${scenario.label}, skor kesiapanmu saat ini ${snap.score}/100. '
                '${snap.scoreSummary} (Balasan demo tanpa AI asli).',
            actionLabel: 'Buka Diagnosis',
            actionRoute: '/diagnosis',
          );

    _store.chatMessages = [..._store.chatMessages, reply];
    await _store.persist();
    return List<ChatMessageData>.unmodifiable(_store.chatMessages);
  }

  @override
  Future<void> clearMessages() async {
    await _store.hydrate();
    _store.chatMessages = <ChatMessageData>[];
    await _store.persist();
  }
}
