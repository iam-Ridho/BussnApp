import 'dart:math';

import 'package:material_ui/material_ui.dart';
import '../../core/pdf/bank_ready_pdf_builder.dart';
import '../../domain/models/app_models.dart';
import '../../domain/repositories/ai_chat_repository.dart';
import '../../domain/repositories/auth_profile_repository.dart';
import '../../domain/repositories/catalog_stock_repository.dart';
import '../../domain/repositories/diagnosis_repository.dart';
import '../../domain/repositories/receipt_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../demo/demo_local_store.dart';
import '../demo/demo_repositories.dart';
import '../dummy.dart';
import 'api_client.dart';

String _newUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

String _todayIso() {
  final now = DateTime.now();
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '${now.year}-$m-$d';
}

String _mapNibToApi(String uiNib) {
  final lower = uiNib.toLowerCase();
  if (lower.contains('sudah') || lower == 'punya') return 'punya';
  if (lower.contains('proses')) return 'proses';
  return 'belum';
}

String _mapNibFromApi(String apiNib) {
  switch (apiNib) {
    case 'punya':
      return BussnDummy.nibStatuses[0];
    case 'proses':
      return BussnDummy.nibStatuses[1];
    default:
      return BussnDummy.nibStatuses[2];
  }
}

int _parseMonths(String duration) {
  final match = RegExp(r'\d+').firstMatch(duration);
  final numVal = int.tryParse(match?.group(0) ?? '') ?? 6;
  if (duration.toLowerCase().contains('tahun')) return numVal * 12;
  return numVal;
}

int _parseEmployees(String emp) {
  final match = RegExp(r'\d+').firstMatch(emp);
  return int.tryParse(match?.group(0) ?? '') ?? 1;
}

class RemoteAuthProfileRepository implements AuthProfileRepository {
  RemoteAuthProfileRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<AuthStateData> loadAuth() async {
    final hasTok = await _api.hasToken();
    if (!hasTok) {
      return _localStore.auth.copyWith(isLoggedIn: false);
    }
    try {
      final me = await _api.get('/me') as Map<String, dynamic>;
      final user = me['user'] as Map<String, dynamic>;
      final biz = me['business'] as Map<String, dynamic>?;
      final setupDone = (biz?['setup_complete'] as bool?) ?? false;
      final updated = _localStore.auth.copyWith(
        email: (user['email'] as String?) ?? _localStore.auth.email,
        name: (biz?['name'] as String?) ?? _localStore.auth.name,
        isLoggedIn: true,
        hasCompletedSetup: setupDone,
        failedAttempts: 0,
        isLocked: false,
      );
      _localStore.auth = updated;
      await _localStore.persist();
      return updated;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _api.clearTokens();
        return _localStore.auth.copyWith(isLoggedIn: false);
      }
      rethrow;
    }
  }

  @override
  Future<AuthActionResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.post(
        '/auth/login',
        body: {'email': email.trim(), 'password': password},
      ) as Map<String, dynamic>;
      await _api.saveTokens(
        accessToken: res['access_token'] as String,
        refreshToken: res['refresh_token'] as String,
      );
      final auth = await loadAuth();
      return AuthActionResult(
        success: true,
        needsSetup: !auth.hasCompletedSetup,
      );
    } on ApiException catch (e) {
      return AuthActionResult(
        success: false,
        locked: e.statusCode == 429 || e.code == 'ACCOUNT_LOCKED',
        errorMessage: e.message,
      );
    }
  }

  @override
  Future<AuthActionResult> register({
    required String name,
    required String email,
    required String password,
    required bool aiConsent,
  }) async {
    try {
      await _api.post(
        '/auth/register',
        body: {
          'email': email.trim(),
          'password': password,
          'consents': [
            {
              'type': 'financial_processing',
              'version': 'v1',
              'granted': true,
            },
            {
              'type': 'ai_processing',
              'version': 'v1',
              'granted': aiConsent,
            },
          ],
        },
      );
      final loginRes = await login(email: email, password: password);
      if (loginRes.success) {
        _localStore.auth = _localStore.auth.copyWith(name: name);
        _localStore.preferences =
            _localStore.preferences.copyWith(aiConsentEnabled: aiConsent);
        await _localStore.persist();
      }
      return loginRes;
    } on ApiException catch (e) {
      return AuthActionResult(success: false, errorMessage: e.message);
    }
  }

  @override
  Future<void> logout() async {
    final rt = await _api.refreshToken;
    if (rt != null && rt.isNotEmpty) {
      try {
        await _api.post('/auth/logout', body: {'refresh_token': rt});
      } catch (_) {}
    }
    await _api.clearTokens();
    _localStore.auth = _localStore.auth.copyWith(isLoggedIn: false);
    await _localStore.persist();
  }

  @override
  Future<void> deleteAccount() async {
    await _api.delete(
      '/me',
      body: {'password': _localStore.auth.password},
    );
    await _api.clearTokens();
    await _localStore.resetToDefault(keepLoggedIn: false);
  }

  @override
  Future<BusinessProfileData> loadProfile() async {
    if (!await _api.hasToken()) return _localStore.profile;
    try {
      final res = await _api.get('/business') as Map<String, dynamic>;
      final b = res['business'] as Map<String, dynamic>;
      final accounts = (res['accounts'] as List<dynamic>? ?? const []);
      final assets = (res['assets'] as List<dynamic>? ?? const []);
      final debts = (res['debts'] as List<dynamic>? ?? const []);
      final openingCash = accounts.isNotEmpty
          ? ((accounts.first as Map<String, dynamic>)['opening_balance'] as num?)
                  ?.toInt() ??
              0
          : 0;
      final totalAssets = assets.fold<int>(
        0,
        (sum, e) => sum + (((e as Map<String, dynamic>)['value'] as num?)?.toInt() ?? 0),
      );
      final totalDebt = debts.fold<int>(
        0,
        (sum, e) =>
            sum + (((e as Map<String, dynamic>)['remaining'] as num?)?.toInt() ?? 0),
      );
      final firstDebt =
          debts.isNotEmpty ? debts.first as Map<String, dynamic> : null;
      final profile = _localStore.profile.copyWith(
        businessName: (b['name'] as String?) ?? _localStore.profile.businessName,
        category: (b['jenis_usaha'] as String?) ?? _localStore.profile.category,
        nibStatus: _mapNibFromApi((b['nib_status'] as String?) ?? 'belum'),
        separationStatus: (b['rekening_terpisah'] as bool? ?? false)
            ? BussnDummy.separationOptions.first
            : BussnDummy.separationOptions[1],
        initialCash: openingCash,
        initialCapital: (b['modal_awal'] as num?)?.toInt() ?? 0,
        initialAsset: totalAssets,
        hasDebt: debts.isNotEmpty,
        lenderName: (firstDebt?['creditor'] as String?) ?? 'Tidak ada',
        initialDebt: totalDebt,
        monthlyInstallment:
            (firstDebt?['monthly_installment'] as num?)?.toInt() ?? 0,
      );
      _localStore.profile = profile;
      await _localStore.persist();
      return profile;
    } on ApiException {
      return _localStore.profile;
    }
  }

  @override
  Future<BusinessProfileData> saveProfile(
    BusinessProfileData profile, {
    bool markSetupComplete = true,
  }) async {
    await _api.put(
      '/business/profile',
      body: {
        'name': profile.businessName,
        'jenis_usaha': profile.category,
        'lama_usaha_bulan': _parseMonths(profile.duration),
        'jumlah_karyawan': _parseEmployees(profile.employeeCount),
        'nib_status': _mapNibToApi(profile.nibStatus),
        'rekening_terpisah':
            profile.separationStatus == BussnDummy.separationOptions.first,
      },
    );
    await _api.put(
      '/business/setup',
      body: {
        'saldo_kas_awal': profile.initialCash,
        'modal_awal': profile.initialCapital,
        'assets': profile.initialAsset > 0
            ? [
                {'name': 'Aset Tetap Awal', 'value': profile.initialAsset}
              ]
            : <Map<String, dynamic>>[],
        'debts': profile.hasDebt && profile.initialDebt > 0
            ? [
                {
                  'creditor': profile.lenderName,
                  'remaining': profile.initialDebt,
                  'monthly_installment': profile.monthlyInstallment,
                }
              ]
            : <Map<String, dynamic>>[],
        'lewati': !markSetupComplete,
      },
    );
    _localStore.profile = profile;
    if (markSetupComplete) {
      _localStore.auth = _localStore.auth.copyWith(hasCompletedSetup: true);
    }
    await _localStore.persist();
    return profile;
  }

  @override
  Future<AppPreferencesData> loadPreferences() async {
    return _localStore.preferences;
  }

  @override
  Future<AppPreferencesData> setAiConsent(bool enabled) async {
    if (await _api.hasToken()) {
      await _api.put(
        '/me/consents',
        body: {'type': 'ai_processing', 'version': 'v1', 'granted': enabled},
      );
    }
    final next = _localStore.preferences.copyWith(aiConsentEnabled: enabled);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> setReduceMotion(bool enabled) async {
    final next = _localStore.preferences.copyWith(reduceMotion: enabled);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> setOfflinePreview(bool enabled) async {
    final next = _localStore.preferences.copyWith(offlinePreview: enabled);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> setScenario(DemoScenario scenario) async {
    final next = _localStore.preferences.copyWith(scenario: scenario);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> toggleDayOneStep(int stepIndex) async {
    final steps = List<int>.from(_localStore.preferences.completedDayOneSteps);
    if (steps.contains(stepIndex)) {
      steps.remove(stepIndex);
    } else {
      steps.add(stepIndex);
    }
    final next = _localStore.preferences.copyWith(completedDayOneSteps: steps);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<void> resetDemoData() => _localStore.resetToDefault();
}

class RemoteTransactionRepository implements TransactionRepository {
  RemoteTransactionRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  AppTransaction _fromApi(Map<String, dynamic> m) {
    final type = (m['type'] as String?) ?? 'expense';
    final isIncome = type == 'sale' || type == 'capital_in';
    final occ = (m['occurred_on'] as String?) ?? _todayIso();
    final cat = (m['category_code'] as String?) ?? (isIncome ? 'penjualan' : 'lainnya');
    final note = (m['note'] as String?) ?? '';
    return AppTransaction(
      id: m['id'] as String,
      title: note.isNotEmpty ? note : (isIncome ? 'Penjualan' : 'Pengeluaran ($cat)'),
      subtitle: '${m['source'] ?? 'manual'} • $occ',
      dateText: occ == _todayIso() ? 'Hari ini' : occ,
      amount: (m['amount'] as num).toInt(),
      isIncome: isIncome,
      categoryCode: cat,
      tag: (m['tag'] as String?) ?? 'usaha',
      sourceLabel: (m['source'] as String?) ?? 'manual',
      isToday: occ == _todayIso(),
    );
  }

  @override
  Future<List<AppTransaction>> getTransactions() async {
    if (!await _api.hasToken()) return _localStore.transactions;
    try {
      final res = await _api.get('/transactions', query: {'limit': '100'})
          as Map<String, dynamic>;
      final items = (res['items'] as List<dynamic>? ?? const [])
          .map((e) => _fromApi(e as Map<String, dynamic>))
          .toList();
      _localStore.transactions = items;
      await _localStore.persist();
      return items;
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<AppTransaction> addTransaction(AppTransaction tx) async {
    final res = await _api.post(
      '/transactions',
      body: {
        'client_uuid': _newUuidV4(),
        'type': tx.isIncome ? 'sale' : 'expense',
        if (!tx.isIncome) 'category_code': tx.categoryCode,
        'amount': tx.amount,
        'occurred_on': _todayIso(),
        'tag': tx.tag,
        'source': 'manual',
        'note': tx.title,
      },
    ) as Map<String, dynamic>;
    return _fromApi(res['transaction'] as Map<String, dynamic>);
  }

  @override
  Future<AppTransaction> updateTransaction(AppTransaction tx) async {
    final res = await _api.patch(
      '/transactions/${tx.id}',
      body: {
        'amount': tx.amount,
        'tag': tx.tag,
        'note': tx.title,
      },
    ) as Map<String, dynamic>;
    return _fromApi(res['transaction'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _api.delete('/transactions/$id');
  }

  @override
  Future<void> restoreTransaction(AppTransaction tx, int index) async {
    await addTransaction(tx);
  }

  @override
  Future<int> bulkUpdateTag(Set<String> ids, String tag) async {
    final res = await _api.post(
      '/transactions/bulk-tag',
      body: {'ids': ids.toList(), 'tag': tag},
    ) as Map<String, dynamic>;
    return (res['updated'] as num).toInt();
  }

  @override
  Future<int> getTodaySalesTotal() async {
    final today = _todayIso();
    final txs = await getTransactions();
    return txs
        .where((t) => t.isIncome && t.dateText == 'Hari ini' || t.subtitle.contains(today))
        .fold<int>(0, (sum, t) => sum + t.amount);
  }

  @override
  Future<DailyRecapSummary> previewDailyRecap(int enteredTotal) async {
    final recorded = await getTodaySalesTotal();
    return DailyRecapSummary(
      recordedToday: recorded,
      diffToAdd: enteredTotal > recorded ? enteredTotal - recorded : 0,
    );
  }

  @override
  Future<AppTransaction> saveDailyRecap({
    required int enteredTotal,
    required String dayLabel,
    required String channel,
    required String note,
  }) async {
    final res = await _api.post(
      '/sales/daily-recap',
      body: {'recap_date': _todayIso(), 'total': enteredTotal},
    ) as Map<String, dynamic>;
    final added = (res['added_amount'] as num).toInt();
    return AppTransaction(
      id: (res['transaction_id'] as String?) ?? _newUuidV4(),
      title: 'Rekap Penjualan Harian ($channel)',
      subtitle: note.isEmpty ? dayLabel : note,
      dateText: 'Hari ini',
      amount: added,
      isIncome: true,
      categoryCode: 'penjualan',
      tag: 'usaha',
      sourceLabel: 'daily_recap',
      isToday: true,
    );
  }

  @override
  Future<List<CsvRowSample>> previewCsvImport() =>
      DemoTransactionRepository(_localStore).previewCsvImport();

  @override
  Future<int> commitCsvImport() =>
      DemoTransactionRepository(_localStore).commitCsvImport();
}

class RemoteReceiptRepository implements ReceiptRepository {
  RemoteReceiptRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<ReceiptOcrResult> scanReceipt({bool blurry = false}) {
    // Endpoint /receipts/scan membutuhkan multipart JPEG; fallback ke preview demo bila belum ada file kamera.
    return DemoReceiptRepository(_localStore).scanReceipt(blurry: blurry);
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
    final txRes = await _api.post(
      '/transactions',
      body: {
        'client_uuid': _newUuidV4(),
        'type': 'expense',
        'category_code': categoryCode,
        'amount': totalAmount,
        'occurred_on': _todayIso(),
        'tag': tag,
        'source': 'receipt',
        'note': storeName,
      },
    ) as Map<String, dynamic>;
    final txMap = txRes['transaction'] as Map<String, dynamic>;
    final tx = AppTransaction(
      id: txMap['id'] as String,
      title: storeName,
      subtitle: 'Struk • $categoryName',
      dateText: 'Hari ini',
      amount: totalAmount,
      isIncome: false,
      categoryCode: categoryCode,
      tag: tag,
      sourceLabel: 'Struk',
      isToday: true,
    );
    return ReceiptSaveOutcome(
      transaction: tx,
      receipt: ReceiptSample(
        storeName: storeName,
        dateTimeText: dateText,
        receiptCode: tx.id.substring(0, 8).toUpperCase(),
        categoryTag: categoryName,
        items: items,
        totalText: formatRupiah(totalAmount),
        paymentMethod: 'Tunai',
      ),
      updatedStockNames: items.map((e) => e.name).toList(),
    );
  }
}

class RemoteCatalogStockRepository implements CatalogStockRepository {
  RemoteCatalogStockRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<List<ProductItemData>> getProducts() async {
    if (!await _api.hasToken()) return _localStore.products;
    try {
      final res = await _api.get('/products') as Map<String, dynamic>;
      final items = (res['items'] as List<dynamic>? ?? const []).map((raw) {
        final m = raw as Map<String, dynamic>;
        return ProductItemData(
          id: m['id'] as String,
          name: m['name'] as String,
          category: 'Produk',
          sellPrice: (m['price'] as num).toInt(),
          packagingCost: (m['kemasan_cost'] as num?)?.toInt() ?? 0,
          ingredients: const [],
          demoHppOverride: (m['hpp'] as num?)?.toInt(),
        );
      }).toList();
      return items;
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<ProductItemData?> getProductById(String id) async {
    final list = await getProducts();
    for (final p in list) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<ProductItemData> saveProduct(ProductItemData product) async {
    final body = {
      'name': product.name,
      'price': product.sellPrice,
      'kemasan_cost': product.packagingCost,
      'recipe': const <Map<String, dynamic>>[],
    };
    final Map<String, dynamic> res;
    if (product.id.isEmpty || product.id.startsWith('prod-')) {
      res = await _api.post('/products', body: body) as Map<String, dynamic>;
    } else {
      res = await _api.put('/products/${product.id}', body: body)
          as Map<String, dynamic>;
    }
    return ProductItemData(
      id: res['id'] as String,
      name: res['name'] as String,
      category: product.category,
      sellPrice: (res['price'] as num).toInt(),
      packagingCost: (res['kemasan_cost'] as num?)?.toInt() ?? 0,
      ingredients: product.ingredients,
      demoHppOverride: (res['hpp'] as num?)?.toInt(),
    );
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _api.delete('/products/$id');
  }

  @override
  Future<List<StockItemData>> getStockItems() async {
    if (!await _api.hasToken()) return _localStore.stockItems;
    try {
      final res = await _api.get('/stock') as Map<String, dynamic>;
      return (res['items'] as List<dynamic>? ?? const []).map((raw) {
        final m = raw as Map<String, dynamic>;
        return StockItemData(
          id: m['id'] as String,
          name: m['canonical_name'] as String,
          quantity: double.tryParse('${m['stock_qty']}') ?? 0,
          unit: (m['unit'] as String?) ?? 'pcs',
          minThreshold: 3,
          lastPriceText: '-',
        );
      }).toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  @override
  Future<StockItemData> adjustStock(
    String itemId,
    double deltaQty, {
    String reason = 'adjust',
  }) async {
    if (!await _api.hasToken()) {
      return DemoCatalogStockRepository(_localStore).adjustStock(
        itemId,
        deltaQty,
        reason: reason,
      );
    }
    await _api.post(
      '/stock/adjust',
      body: {
        'item_master_id': itemId,
        'delta': deltaQty,
        'reason': reason,
      },
    );
    final items = await getStockItems();
    for (final item in items) {
      if (item.id == itemId) return item;
    }
    return DemoCatalogStockRepository(_localStore).adjustStock(
      itemId,
      deltaQty,
      reason: reason,
    );
  }
}

String _isoDate(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d';
}

double? _toDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

String _formatPercentFromRatio(dynamic raw) {
  final v = _toDouble(raw);
  if (v == null || !v.isFinite) return '-';
  final pct = v.abs() <= 1.0 ? v * 100.0 : v;
  return '${pct.toStringAsFixed(1).replaceAll('.', ',')}%';
}

String _mapGoalToApi(String goalId) {
  switch (goalId) {
    case 'alat':
    case 'tambah_alat':
      return 'tambah_alat';
    case 'cabang':
    case 'buka_cabang':
      return 'buka_cabang';
    case 'stok':
    case 'tambah_stok':
      return 'tambah_stok';
    default:
      return 'tambah_alat';
  }
}

IconData _indicatorIconForCode(String code) {
  switch (code.toUpperCase()) {
    case 'P':
      return Icons.percent_rounded;
    case 'C':
      return Icons.payments_outlined;
    case 'G':
      return Icons.show_chart_rounded;
    case 'E':
      return Icons.inventory_2_outlined;
    case 'D':
      return Icons.edit_calendar_rounded;
    case 'B':
      return Icons.account_balance_outlined;
    case 'A':
      return Icons.account_balance_wallet_outlined;
    default:
      return Icons.insights_rounded;
  }
}

String _shortMonthLabel(String isoDate) {
  const months = [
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
  final parsed = DateTime.tryParse(isoDate);
  if (parsed == null) return isoDate;
  return months[(parsed.month - 1).clamp(0, 11)];
}

String _mapGranularityLabel(String raw, int fallbackDays) {
  switch (raw.toLowerCase()) {
    case 'harian':
    case 'daily':
      return 'Harian';
    case 'mingguan':
    case 'weekly':
      return 'Mingguan';
    case 'bulanan':
    case 'monthly':
      return 'Bulanan';
    default:
      return reportGranularityForDays(fallbackDays);
  }
}

class RemoteReportRepository implements ReportRepository {
  RemoteReportRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  ReportPeriodSample _mapReportPeriod({
    required String id,
    required String label,
    required String dateRange,
    required Map<String, dynamic> pl,
    required Map<String, dynamic> cf,
    required Map<String, dynamic> bs,
    required Map<String, dynamic>? trends,
    required int rangeDays,
    required ReportPeriodSample fallback,
  }) {
    final omzet = (pl['omzet'] as num?)?.toInt() ?? 0;
    final hpp = (pl['hpp'] as num?)?.toInt() ?? 0;
    final labaKotor = (pl['laba_kotor'] as num?)?.toInt() ?? (omzet - hpp);
    final opexTotal = (pl['opex_total'] as num?)?.toInt() ?? 0;
    final opexByCat =
        (pl['opex_by_category'] as Map<String, dynamic>? ?? const {});
    final labaOp = (pl['laba_operasional'] as num?)?.toInt() ?? 0;
    final hppLabel = (pl['hpp_label'] as String?) ??
        (pl['hpp_method'] as String?) ??
        'estimasi dari pembelian bahan';
    final grossMarginText = _formatPercentFromRatio(pl['gm']);
    final netMarginText = _formatPercentFromRatio(pl['nm']);

    final kasMasuk = (cf['kas_masuk'] as num?)?.toInt() ?? 0;
    final kasKeluar = (cf['kas_keluar'] as num?)?.toInt() ?? 0;
    final arusBersih = (cf['arus_bersih'] as num?)?.toInt() ?? 0;
    final saldoAkhir = (cf['saldo_akhir'] as num?)?.toInt() ?? 0;
    final runwayBulan = _toDouble(cf['runway_bulan']);
    final runwayText = formatRunwayLabel(
      runwayBulan,
      hasExpense: kasKeluar > 0,
    );

    final aset = bs['aset'] as Map<String, dynamic>? ?? const {};
    final kasAset = (aset['kas'] as num?)?.toInt() ?? 0;
    final stokAset = (aset['stok'] as num?)?.toInt() ?? 0;
    final tetapAset = (aset['tetap'] as num?)?.toInt() ?? 0;
    final totalAset =
        (aset['total'] as num?)?.toInt() ?? (kasAset + stokAset + tetapAset);
    final utang = (bs['utang'] as num?)?.toInt() ?? 0;
    final modal = (bs['modal'] as num?)?.toInt() ?? 0;

    final series = (trends?['series'] as List<dynamic>? ?? const []);
    final granularity = _mapGranularityLabel(
      (trends?['granularity'] as String?) ?? '',
      rangeDays,
    );

    final liveBars = series.isNotEmpty
        ? series.asMap().entries.map((entry) {
            final m = entry.value as Map<String, dynamic>;
            final dateStr = (m['date'] as String?) ?? '';
            final labelPt = dateStr.length >= 10
                ? dateStr.substring(8, 10)
                : 'T${entry.key + 1}';
            final omzetVal = ((m['omzet'] as num?)?.toDouble() ?? 0) / 500000.0;
            return TrendBarSample(labelPt, omzetVal);
          }).toList()
        : fallback.bars;

    final expenseBars = series.isNotEmpty
        ? series.asMap().entries.map((entry) {
            final m = entry.value as Map<String, dynamic>;
            final dateStr = (m['date'] as String?) ?? '';
            final labelPt = dateStr.length >= 10
                ? dateStr.substring(8, 10)
                : 'T${entry.key + 1}';
            final expVal =
                ((m['pengeluaran'] as num?)?.toDouble() ?? 0) / 500000.0;
            return TrendBarSample(labelPt, expVal);
          }).toList()
        : fallback.expenseBars;

    final marginBars = series.isNotEmpty
        ? series.asMap().entries.map((entry) {
            final m = entry.value as Map<String, dynamic>;
            final dateStr = (m['date'] as String?) ?? '';
            final labelPt = dateStr.length >= 10
                ? dateStr.substring(8, 10)
                : 'T${entry.key + 1}';
            final rawMargin = _toDouble(m['margin']) ?? 0.0;
            final pct = rawMargin.abs() <= 1.0 ? rawMargin * 100.0 : rawMargin;
            return TrendBarSample(labelPt, pct.clamp(0.0, 100.0));
          }).toList()
        : fallback.marginBars;

    final maxY = liveBars.fold<double>(
      8,
      (mx, b) => b.value + 1 > mx ? b.value + 1 : mx,
    );

    final plLines = <ReportLineSample>[
      ReportLineSample(
        label: 'Pendapatan Penjualan',
        amountText: formatRupiah(omzet),
        isPositive: true,
      ),
      ReportLineSample(
        label: 'Harga Pokok Penjualan (HPP)',
        amountText: '-${formatRupiah(hpp)}',
        isNegative: true,
      ),
      ReportLineSample(
        label: 'Laba Kotor',
        amountText: formatRupiah(labaKotor),
        isTotal: true,
      ),
      if (opexByCat.isNotEmpty)
        for (final entry in opexByCat.entries)
          ReportLineSample(
            label: 'Beban: ${entry.key}',
            amountText: '-${formatRupiah((entry.value as num?)?.toInt() ?? 0)}',
          )
      else
        ReportLineSample(
          label: 'Total Beban Operasional',
          amountText: '-${formatRupiah(opexTotal)}',
        ),
      ReportLineSample(
        label: 'Laba Operasional',
        amountText: formatRupiah(labaOp),
        isTotal: true,
        isPositive: labaOp >= 0,
        isNegative: labaOp < 0,
      ),
    ];

    return ReportPeriodSample(
      id: id,
      label: label,
      dateRange: dateRange,
      netProfitText: formatRupiah(labaOp),
      netProfitDelta: 'Omzet ${formatRupiah(omzet)} • Margin bersih $netMarginText',
      netCashText: formatRupiah(arusBersih),
      netCashDelta: 'Saldo akhir kas ${formatRupiah(saldoAkhir)}',
      totalAssetsText: formatRupiah(totalAset),
      balanceCheckText: 'Modal ${formatRupiah(modal)} • Utang ${formatRupiah(utang)}',
      chartTitle: 'Tren Omzet ($label)',
      chartUnit: 'x Rp500 rb',
      chartMaxY: maxY,
      bars: liveBars,
      expenseBars: expenseBars,
      marginBars: marginBars,
      profitLossLines: plLines,
      cashFlowLines: [
        ReportLineSample(
          label: 'Kas Masuk',
          amountText: '+${formatRupiah(kasMasuk)}',
          isPositive: true,
        ),
        ReportLineSample(
          label: 'Kas Keluar',
          amountText: '-${formatRupiah(kasKeluar)}',
          isNegative: true,
        ),
        ReportLineSample(
          label: 'Arus Kas Bersih',
          amountText: formatRupiah(arusBersih),
          isPositive: arusBersih >= 0,
          isNegative: arusBersih < 0,
        ),
        ReportLineSample(
          label: 'Saldo Akhir Kas',
          amountText: formatRupiah(saldoAkhir),
          isTotal: true,
          isPositive: saldoAkhir >= 0,
        ),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset: Kas & Bank', amountText: formatRupiah(kasAset)),
        ReportLineSample(label: 'Aset: Nilai Stok', amountText: formatRupiah(stokAset)),
        ReportLineSample(label: 'Aset: Aset Tetap', amountText: formatRupiah(tetapAset)),
        ReportLineSample(
          label: 'Total Aset',
          amountText: formatRupiah(totalAset),
          isTotal: true,
        ),
        ReportLineSample(label: 'Total Utang', amountText: formatRupiah(utang)),
        ReportLineSample(
          label: 'Modal Bersih',
          amountText: formatRupiah(modal),
          isTotal: true,
          isPositive: modal >= 0,
        ),
      ],
      hppMethodLabel: hppLabel,
      grossMarginText: grossMarginText,
      netMarginText: netMarginText,
      runwayText: runwayText,
      granularityLabel: granularity,
    );
  }

  Future<ReportPeriodSample> _fetchReportRange({
    required String id,
    required String label,
    required DateTime start,
    required DateTime end,
    required ReportPeriodSample fallback,
  }) async {
    final from = _isoDate(start);
    final to = _isoDate(end);
    final days = end.difference(start).inDays + 1;
    final trendRange = days <= 35
        ? '30d'
        : days <= 100
            ? '3m'
            : days <= 190
                ? '6m'
                : '1y';

    final pl = await _api.get(
      '/reports/profit-loss',
      query: {'from': from, 'to': to},
    ) as Map<String, dynamic>;
    final cf = await _api.get(
      '/reports/cash-flow',
      query: {'from': from, 'to': to},
    ) as Map<String, dynamic>;
    final bs = await _api.get(
      '/reports/balance-sheet',
      query: {'as_of': to},
    ) as Map<String, dynamic>;
    final tr = await _api.get(
      '/reports/trends',
      query: {'range': trendRange},
    ) as Map<String, dynamic>?;

    final rangeText =
        '${BankReadyPdfBuilder.formatDateId(start)} – ${BankReadyPdfBuilder.formatDateId(end)} ($days hari)';
    return _mapReportPeriod(
      id: id,
      label: label,
      dateRange: rangeText,
      pl: pl,
      cf: cf,
      bs: bs,
      trends: tr,
      rangeDays: days,
      fallback: fallback,
    );
  }

  @override
  Future<List<ReportPeriodSample>> getAllPeriods() async {
    final fallback = await DemoReportRepository(_localStore).getAllPeriods();
    if (!await _api.hasToken()) return fallback;
    try {
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month, 1);
      final livePeriod = await _fetchReportRange(
        id: 'live',
        label: 'Bulan Berjalan',
        start: monthStart,
        end: now,
        fallback: fallback.first,
      );
      return [livePeriod, ...fallback.skip(1)];
    } on ApiException {
      return fallback;
    }
  }

  @override
  Future<ReportPeriodSample> getReport(String periodId) async {
    final all = await getAllPeriods();
    return all.firstWhere((e) => e.id == periodId, orElse: () => all.first);
  }

  @override
  Future<ReportPeriodSample> getCustomRangeReport(
    DateTime start,
    DateTime end,
  ) async {
    final safeStart = start.isAfter(end) ? end : start;
    final safeEnd = start.isAfter(end) ? start : end;
    final fallback = await DemoReportRepository(_localStore)
        .getCustomRangeReport(safeStart, safeEnd);
    if (!await _api.hasToken()) return fallback;
    try {
      return await _fetchReportRange(
        id: 'custom',
        label: 'Rentang bebas',
        start: safeStart,
        end: safeEnd,
        fallback: fallback,
      );
    } on ApiException {
      return fallback;
    }
  }

  @override
  Future<PdfExportOutcome> exportPdf(String periodId) async {
    if (!await _api.hasToken()) {
      return DemoReportRepository(_localStore).exportPdf(periodId);
    }
    try {
      final stopwatch = Stopwatch()..start();
      final now = DateTime.now();
      final from = DateTime(now.year, now.month, 1);
      final pack = await _api.get(
        '/reports/bank-pack',
        query: {'from': _isoDate(from), 'to': _isoDate(now)},
      ) as Map<String, dynamic>;

      final profil = pack['profil'] as Map<String, dynamic>? ?? const {};
      final skor = pack['skor'] as Map<String, dynamic>? ?? const {};
      final pl = pack['laba_rugi'] as Map<String, dynamic>? ?? const {};
      final cf = pack['arus_kas'] as Map<String, dynamic>? ?? const {};
      final bs = pack['neraca'] as Map<String, dynamic>? ?? const {};
      final tr = pack['tren'] as Map<String, dynamic>?;

      final fallbackReport =
          await DemoReportRepository(_localStore).getReport(periodId);
      final report = _mapReportPeriod(
        id: periodId,
        label: 'Bank Pack',
        dateRange: '${pack['period_start']} s.d. ${pack['period_end']}',
        pl: pl,
        cf: cf,
        bs: bs,
        trends: tr,
        rangeDays: now.difference(from).inDays + 1,
        fallback: fallbackReport,
      );

      final hariData = (skor['hari_data'] as num?)?.toInt() ?? 0;
      final confLabel = (skor['confidence_label'] as String?) ?? 'Rendah';
      final confLower = confLabel.toLowerCase();
      final confLevel = confLower.contains('tinggi')
          ? ConfidenceLevel.tinggi
          : confLower.contains('sedang')
              ? ConfidenceLevel.sedang
              : ConfidenceLevel.rendah;

      final fallbackDiag = await DemoDiagnosisRepository(_localStore)
          .getDiagnosis(_localStore.preferences.scenario);
      final diag = DiagnosisScenarioSnapshot(
        scenario: fallbackDiag.scenario,
        score: (skor['score'] as num?)?.toInt() ?? fallbackDiag.score,
        scoreSummary: (skor['category'] as String?) ?? fallbackDiag.scoreSummary,
        streakLabel: fallbackDiag.streakLabel,
        streakNote: fallbackDiag.streakNote,
        confidence: ConfidenceSample(
          level: confLevel,
          shortReason: confLabel,
          suggestion: fallbackDiag.confidence.suggestion,
          factors: fallbackDiag.confidence.factors,
        ),
        indicators: fallbackDiag.indicators,
        bepRevenueText: fallbackDiag.bepRevenueText,
        bepUnitsText: fallbackDiag.bepUnitsText,
        bepNote: fallbackDiag.bepNote,
        problems: fallbackDiag.problems,
        growthUnlocked: fallbackDiag.growthUnlocked,
        growthUnlockReason: fallbackDiag.growthUnlockReason,
        dataDays: hariData,
        isProvisional: (skor['is_provisional'] as bool?) ?? false,
      );

      final businessName = (profil['nama_usaha'] as String?)?.trim();
      final resolvedBusiness = (businessName != null && businessName.isNotEmpty)
          ? businessName
          : _localStore.profile.businessName;
      final generatedAt =
          DateTime.tryParse((pack['generated_at'] as String?) ?? '') ?? now;

      final payload = BankReadyPdfPayload(
        ownerName: _localStore.auth.name,
        businessName: resolvedBusiness,
        businessCategory:
            (profil['jenis_usaha'] as String?) ?? _localStore.profile.category,
        nibStatus: _mapNibFromApi((profil['nib_status'] as String?) ?? 'belum'),
        separationStatus: (profil['rekening_terpisah'] as bool? ?? false)
            ? BussnDummy.separationOptions.first
            : BussnDummy.separationOptions[1],
        report: report,
        diagnosis: diag,
        generatedAt: generatedAt,
        disclaimerText: BussnDummy.disclaimerText,
      );

      final pdfBytes = await BankReadyPdfBuilder.build(payload);
      stopwatch.stop();

      return PdfExportOutcome(
        fileName: BankReadyPdfBuilder.buildFileName(
          businessName: resolvedBusiness,
          periodId: periodId,
        ),
        periodLabel: report.label,
        generatedAtText: BankReadyPdfBuilder.formatDateId(generatedAt),
        pdfBytes: pdfBytes,
        sizeBytes: pdfBytes.lengthInBytes,
        durationMs: stopwatch.elapsedMilliseconds,
        hppMethodLabel: report.hppMethodLabel,
        dataDays: hariData,
        insufficientDataLabel: payload.insufficientDataLabel,
      );
    } on ApiException {
      return DemoReportRepository(_localStore).exportPdf(periodId);
    }
  }
}

class RemoteDiagnosisRepository implements DiagnosisRepository {
  RemoteDiagnosisRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<DiagnosisScenarioSnapshot> getDiagnosis(DemoScenario scenario) async {
    final fallback =
        await DemoDiagnosisRepository(_localStore).getDiagnosis(scenario);
    if (!await _api.hasToken()) return fallback;
    try {
      final diag = await _api.get('/diagnosis') as Map<String, dynamic>;
      final gate = await _api.get('/diagnosis/gate') as Map<String, dynamic>;
      final probRes = await _api.get('/problems') as Map<String, dynamic>;

      // Panggilan tambahan (riwayat skor bulanan, anomali, narasi AI) bersifat resilient
      List<TrendBarSample> monthlyTrend = const [];
      try {
        final histRes = await _api.get(
          '/diagnosis/history',
          query: {'months': '6'},
        ) as Map<String, dynamic>;
        final snaps = (histRes['snapshots'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .toList()
            .reversed;
        monthlyTrend = snaps
            .map(
              (s) => TrendBarSample(
                _shortMonthLabel((s['month'] as String?) ?? ''),
                ((s['score'] as num?)?.toDouble() ?? 0).clamp(0.0, 100.0),
              ),
            )
            .toList();
      } on ApiException {
        monthlyTrend = fallback.monthlyScoreTrend;
      }

      List<AnomalyAlertSample> liveAnomalies = const [];
      try {
        final anomRes = await _api.get(
          '/anomalies',
          query: {'status': 'baru'},
        ) as Map<String, dynamic>;
        final anomItems = (anomRes['items'] as List<dynamic>? ?? const []);
        liveAnomalies = anomItems.map((raw) {
          final m = raw as Map<String, dynamic>;
          final facts = m['facts'] as Map<String, dynamic>? ?? const {};
          final sevStr = ((m['severity'] as String?) ?? 'sedang').toLowerCase();
          final sev = sevStr == 'tinggi'
              ? ProblemSeverity.tinggi
              : ProblemSeverity.sedang;
          final oldVal = facts['median_lama'] ??
              facts['rata_rata'] ??
              facts['harga_lama'];
          final newVal = facts['harga_baru'] ??
              facts['minggu_ini'] ??
              facts['nilai_baru'];
          return AnomalyAlertSample(
            id: (m['id'] as String?) ?? _newUuidV4(),
            ruleId: (m['code'] as String?) ?? 'A01',
            title: (m['summary'] as String?)?.isNotEmpty == true
                ? m['summary'] as String
                : 'Lonjakan terdeteksi (${m['code'] ?? 'A01'})',
            oldValueText: oldVal is num
                ? 'Acuan sebelumnya: ${formatRupiah(oldVal.toInt())}'
                : 'Acuan sebelumnya: ${oldVal ?? '-'}',
            newValueText: newVal is num
                ? 'Nilai terbaru: ${formatRupiah(newVal.toInt())}'
                : 'Nilai terbaru: ${newVal ?? '-'}',
            merchantOrCategory: (facts['merchant'] as String?) ??
                (facts['category'] as String?) ??
                (facts['item_name'] as String?) ??
                'Catatan Usaha',
            severity: sev,
            detectedDateText: _shortMonthLabel(
              (m['created_at'] as String?) ?? _todayIso(),
            ),
          );
        }).toList();
      } on ApiException {
        liveAnomalies = const [];
      }

      NarrativeExplanationSample liveNarrative = fallback.narrative;
      try {
        final now = DateTime.now();
        final start = now.subtract(const Duration(days: 29));
        final narRes = await _api.post(
          '/ai/narrative',
          body: {
            'period': {'start': _isoDate(start), 'end': _isoDate(now)},
          },
        ) as Map<String, dynamic>;
        final narText = (narRes['narrative'] as String?) ?? '';
        final fallbackUsed = (narRes['fallback_used'] as bool?) ?? false;
        if (narText.isNotEmpty) {
          liveNarrative = NarrativeExplanationSample(
            aiText: fallbackUsed ? fallback.narrative.aiText : narText,
            fallbackText: fallbackUsed ? narText : fallback.narrative.fallbackText,
          );
        }
      } on ApiException {
        // AI_CONSENT_REQUIRED atau gagal -> tetap pakai fallback deterministik
      }

      final conf = diag['confidence'] as Map<String, dynamic>? ?? const {};
      final levelStr = ((conf['level'] as String?) ?? 'sedang').toLowerCase();
      final level = ConfidenceLevel.values.firstWhere(
        (e) => e.name == levelStr,
        orElse: () => ConfidenceLevel.sedang,
      );
      final reasons = (gate['reasons'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();

      final asOfText = (diag['as_of'] as String?) ?? _todayIso();
      final rawIndicators = (diag['indicators'] as List<dynamic>? ?? const []);
      final liveIndicators = rawIndicators.isNotEmpty
          ? rawIndicators.asMap().entries.map((entry) {
              final m = entry.value as Map<String, dynamic>;
              final code = (m['code'] as String?) ?? '';
              final name = (m['name'] as String?) ?? 'Indikator';
              final scoreVal = (m['score'] as num?)?.toInt();
              final missingReq = m['missing_requirement'] as String?;
              final inputsMap = m['inputs'] as Map<String, dynamic>? ?? const {};
              final inputSummary = inputsMap.isNotEmpty
                  ? inputsMap.entries
                      .take(3)
                      .map((e) => '${e.key}: ${e.value}')
                      .join(' • ')
                  : 'Dihitung dari catatan transaksi bertag usaha.';
              return IndicatorDetailSample(
                indicator: IndicatorSample(
                  name: '${entry.key + 1}. $name',
                  score: scoreVal,
                  icon: _indicatorIconForCode(code),
                  requirementNote: missingReq,
                ),
                summary: scoreVal != null
                    ? 'Skor indikator $name saat ini $scoreVal/100.'
                    : (missingReq ?? 'Data belum mencukupi untuk indikator ini.'),
                tip: scoreVal != null && scoreVal < 70
                    ? 'Fokus perbaiki faktor pendorong utama pada indikator $name.'
                    : 'Pertahankan konsistensi pencatatan untuk menjaga indikator ini.',
                formulaPlainText:
                    'Indikator $name (bobot ${m['weight'] ?? '-'}) dihitung deterministik oleh Rule Engine server.',
                inputValuesText: inputSummary,
                dataDateText: 'Data s.d. $asOfText',
              );
            }).toList()
          : fallback.indicators;

      final probItems = (probRes['items'] as List<dynamic>? ?? const []);
      final liveProblems = probItems.map((raw) {
        final m = raw as Map<String, dynamic>;
        final sevStr = ((m['severity'] as String?) ?? 'sedang').toLowerCase();
        final sev = ProblemSeverity.values.firstWhere(
          (e) => e.name == sevStr,
          orElse: () => ProblemSeverity.sedang,
        );
        final facts = m['facts'] as Map<String, dynamic>? ?? const {};
        final ruleId = (m['rule_id'] as String?) ?? 'R00';
        final dampak = (m['dampak'] as num?)?.toInt();
        final kemudahan = (m['kemudahan'] as num?)?.toInt();
        final priority = (m['priority'] as num?)?.toInt();
        return ProblemSample(
          ruleCode: ruleId,
          title: (facts['title'] as String?) ?? 'Masalah $ruleId',
          triggerText: (facts['pemicu'] as String?) ??
              'Prioritas ${priority ?? 1}',
          severity: sev,
          description: (facts['description'] as String?) ??
              'Terdeteksi oleh Rule Engine ($ruleId).',
          impactScore: dampak,
          easeScore: kemudahan,
          priorityScore: priority,
        );
      }).toList();

      final bepMap = diag['breakeven'] as Map<String, dynamic>?;
      final bepCanCompute = (bepMap?['dapat_dihitung'] as bool?) ?? false;
      final bepHarian = (bepMap?['bep_harian'] as num?)?.toInt();
      final bepUnit = (bepMap?['bep_unit'] as num?)?.toInt();
      final omzetHarian = (bepMap?['omzet_rata_harian'] as num?)?.toInt();
      final rasioAman = _toDouble(bepMap?['rasio_aman']);
      final bepWarning = (bepMap?['peringatan'] as bool?) ?? false;

      return DiagnosisScenarioSnapshot(
        scenario: scenario,
        score: (diag['score'] as num?)?.toInt() ?? fallback.score,
        scoreSummary: (diag['category'] as String?) ?? fallback.scoreSummary,
        streakLabel: fallback.streakLabel,
        streakNote: fallback.streakNote,
        confidence: ConfidenceSample(
          level: level,
          shortReason: (conf['label'] as String?) ??
              (conf['reason'] as String?) ??
              fallback.confidence.shortReason,
          suggestion: (conf['reason'] as String?) ?? fallback.confidence.suggestion,
          factors: fallback.confidence.factors,
        ),
        indicators: liveIndicators,
        bepRevenueText: bepCanCompute && bepHarian != null
            ? '${formatRupiah(bepHarian)} / hari'
            : (bepMap != null ? 'tidak dapat dihitung' : fallback.bepRevenueText),
        bepUnitsText: bepUnit != null
            ? '$bepUnit unit / hari'
            : fallback.bepUnitsText,
        bepNote: (bepMap?['keterangan'] as String?) ?? fallback.bepNote,
        bepDailyAverageText: omzetHarian != null
            ? '${formatRupiah(omzetHarian)} / hari'
            : fallback.bepDailyAverageText,
        bepSafetyRatioText: rasioAman != null
            ? '${rasioAman.toStringAsFixed(1).replaceAll('.', ',')}x ${bepWarning ? "(Di bawah titik impas)" : "(Aman)"}'
            : fallback.bepSafetyRatioText,
        bepBelowSafe: bepWarning,
        problems: liveProblems,
        growthUnlocked: (gate['met'] as bool?) ?? fallback.growthUnlocked,
        growthUnlockReason: reasons.isNotEmpty
            ? reasons.join(' • ')
            : fallback.growthUnlockReason,
        dataDays: (diag['hari_data'] as num?)?.toInt() ?? fallback.dataDays,
        isProvisional: (diag['is_provisional'] as bool?) ?? false,
        scoredIndicatorCount:
            (diag['n_ind'] as num?)?.toInt() ?? fallback.scoredIndicatorCount,
        monthlyScoreTrend: monthlyTrend,
        anomalies: liveAnomalies,
        narrative: liveNarrative,
      );
    } on ApiException {
      return fallback;
    }
  }

  @override
  Future<List<ActionPlanData>> getActionPlans() async {
    if (!await _api.hasToken()) return _localStore.actionPlans;
    try {
      final res = await _api.get('/action-cards') as Map<String, dynamic>;
      final cards = (res['cards'] as List<dynamic>? ?? const []);
      return cards.take(5).map((raw) {
        final m = raw as Map<String, dynamic>;
        final st = (m['status'] as String?) ?? 'belum_mulai';
        final status = st == 'selesai'
            ? ActionStatus.selesai
            : (st == 'dikerjakan'
                ? ActionStatus.sedangJalan
                : ActionStatus.belumMulai);
        return ActionPlanData(
          id: m['id'] as String,
          title: m['title'] as String,
          targetDate: (m['target_date'] as String?) ?? 'Target: 14 hari',
          status: status,
          isPriority: ((m['rank'] as num?)?.toInt() ?? 9) == 1,
          verifiedByData: (m['verified_by_data'] as bool?) ?? false,
          iconKey: 'flag',
        );
      }).toList();
    } on ApiException {
      return _localStore.actionPlans;
    }
  }

  @override
  Future<ActionPlanData> addActionFromProblem(ProblemSample problem) async {
    if (await _api.hasToken()) {
      try {
        await _api.post('/action-plan/generate');
        final cards = await getActionPlans();
        if (cards.isNotEmpty) return cards.first;
      } on ApiException {
        // fallback ke demo bila belum ada masalah aktif di server
      }
    }
    return DemoDiagnosisRepository(_localStore).addActionFromProblem(problem);
  }

  @override
  Future<ActionPlanData> updateActionStatus(
    String id,
    ActionStatus nextStatus,
  ) async {
    final apiStatus = nextStatus == ActionStatus.selesai
        ? 'selesai'
        : (nextStatus == ActionStatus.sedangJalan
            ? 'dikerjakan'
            : 'belum_mulai');
    await _api.patch('/action-cards/$id', body: {'status': apiStatus});
    final list = await getActionPlans();
    return list.firstWhere(
      (e) => e.id == id,
      orElse: () => ActionPlanData(
        id: id,
        title: 'Aksi',
        targetDate: 'Target',
        status: nextStatus,
        isPriority: false,
        verifiedByData: false,
        iconKey: 'flag',
      ),
    );
  }

  @override
  Future<GrowthPlanData> getGrowthPlan() async => _localStore.growthPlan;

  @override
  Future<GrowthPlanData> saveGrowthPlan(GrowthPlanData plan) async {
    if (await _api.hasToken()) {
      await _api.post(
        '/growth/plan',
        body: {
          'goal': _mapGoalToApi(plan.goalId),
          'investasi_min': plan.minInvestRp,
          'investasi_maks': plan.maxInvestRp,
          'assumptions': {
            'mk_min_bulan': plan.workingCapitalMonths,
            'mk_maks_bulan': plan.workingCapitalMonths,
            'cadangan': '0.10',
          },
        },
      );
    }
    _localStore.growthPlan = plan;
    await _localStore.persist();
    return plan;
  }

  @override
  Future<CapitalProjectionResult> previewCapitalProjection({
    required String goalId,
    required int minInvestRp,
    required int maxInvestRp,
    required int workingCapitalMonths,
    bool isMarginThinOrDeclining = false,
  }) async {
    if (!await _api.hasToken()) {
      return DemoDiagnosisRepository(_localStore).previewCapitalProjection(
        goalId: goalId,
        minInvestRp: minInvestRp,
        maxInvestRp: maxInvestRp,
        workingCapitalMonths: workingCapitalMonths,
        isMarginThinOrDeclining: isMarginThinOrDeclining,
      );
    }
    try {
      final safeMin = minInvestRp > 0 ? minInvestRp : 1000000;
      final safeMax = maxInvestRp >= safeMin ? maxInvestRp : safeMin;
      final months = workingCapitalMonths.clamp(1, 2);
      final res = await _api.post(
        '/growth/projection',
        body: {
          'goal': _mapGoalToApi(goalId),
          'investasi_min': safeMin,
          'investasi_maks': safeMax,
          'assumptions': {
            'mk_min_bulan': months,
            'mk_maks_bulan': months,
            'cadangan': '0.10',
          },
        },
      ) as Map<String, dynamic>;

      final mk = res['modal_kerja'] as Map<String, dynamic>? ?? const {};
      final warnings = (res['warnings'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();
      final paybackNote = res['payback_note'] as String?;

      return CapitalProjectionResult(
        minTotalRp: (res['kebutuhan_min'] as num?)?.toInt() ?? safeMin,
        maxTotalRp: (res['kebutuhan_maks'] as num?)?.toInt() ?? safeMax,
        rangeText: (res['kebutuhan_display'] as String?) ??
            '${formatRupiah(safeMin)} – ${formatRupiah(safeMax)}',
        workingCapitalText:
            'Modal kerja: ${(mk['display'] as String?) ?? '-'}',
        reserveBufferText: 'Termasuk cadangan risiko 10% (Rule Engine server)',
        paybackText:
            (res['payback_display'] as String?) ?? 'tidak dapat dihitung',
        paybackWarning: warnings.isNotEmpty
            ? warnings.join(' • ')
            : paybackNote,
        disclaimerText: (res['disclaimer'] as String?) ??
            'Rentang ini perkiraan, bukan jaminan pembiayaan.',
      );
    } on ApiException {
      return DemoDiagnosisRepository(_localStore).previewCapitalProjection(
        goalId: goalId,
        minInvestRp: minInvestRp,
        maxInvestRp: maxInvestRp,
        workingCapitalMonths: workingCapitalMonths,
        isMarginThinOrDeclining: isMarginThinOrDeclining,
      );
    }
  }

  @override
  Future<void> markAnomaly(String anomalyId, AnomalyFeedback feedback) async {
    if (!await _api.hasToken()) return;
    if (feedback == AnomalyFeedback.belumDitandai) return;
    final apiStatus =
        feedback == AnomalyFeedback.wajar ? 'wajar' : 'salah_catat';
    await _api.patch('/anomalies/$anomalyId', body: {'status': apiStatus});
  }
}

class RemoteAiChatRepository implements AiChatRepository {
  RemoteAiChatRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<List<ChatMessageData>> getMessages() async {
    if (!await _api.hasToken()) return _localStore.chatMessages;
    try {
      final res = await _api.get('/ai/consult/history') as Map<String, dynamic>;
      final msgs = (res['messages'] as List<dynamic>? ?? const []);
      return msgs.map((raw) {
        final m = raw as Map<String, dynamic>;
        return ChatMessageData(
          isUser: m['role'] == 'user',
          text: (m['content'] as String?) ?? '',
        );
      }).toList();
    } on ApiException {
      return _localStore.chatMessages;
    }
  }

  @override
  Future<List<ChatMessageData>> sendMessage(
    String prompt, {
    required DemoScenario scenario,
  }) async {
    final current = List<ChatMessageData>.from(await getMessages())
      ..add(ChatMessageData(isUser: true, text: prompt));
    try {
      final res = await _api.post(
        '/ai/consult',
        body: {'question': prompt},
      ) as Map<String, dynamic>;
      final answer = (res['answer'] as String?) ??
          (res['refusal_reason'] as String?) ??
          'Tidak ada respons.';
      current.add(ChatMessageData(isUser: false, text: answer));
    } on ApiException catch (e) {
      current.add(ChatMessageData(isUser: false, text: e.message));
    }
    _localStore.chatMessages = current;
    await _localStore.persist();
    return current;
  }

  @override
  Future<void> clearMessages() async {
    _localStore.chatMessages = const [];
    await _localStore.persist();
  }
}
