import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/demo/demo_local_store.dart';
import '../data/demo/demo_repositories.dart';
import '../data/remote/api_client.dart';
import '../data/remote/remote_repositories.dart';
import '../data/dummy.dart';
import '../domain/models/app_models.dart';
import '../domain/repositories/ai_chat_repository.dart';
import '../domain/repositories/auth_profile_repository.dart';
import '../domain/repositories/catalog_stock_repository.dart';
import '../domain/repositories/diagnosis_repository.dart';
import '../domain/repositories/receipt_repository.dart';
import '../domain/repositories/report_repository.dart';
import '../domain/repositories/transaction_repository.dart';

// ---------------------------------------------------------------------------
// 1. Provider Storage & 7 Antarmuka Repository
//    Tim backend cukup mengganti override 7 provider repository di bawah ini!
// ---------------------------------------------------------------------------

final demoLocalStoreProvider = Provider<DemoLocalStore>((ref) {
  return DemoLocalStore();
});

final apiClientProvider = Provider<BussnApiClient>((ref) {
  return BussnApiClient();
});

final authProfileRepositoryProvider = Provider<AuthProfileRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoAuthProfileRepository(store);
  return RemoteAuthProfileRepository(ref.watch(apiClientProvider), store);
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoTransactionRepository(store);
  return RemoteTransactionRepository(ref.watch(apiClientProvider), store);
});

final receiptRepositoryProvider = Provider<ReceiptRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoReceiptRepository(store);
  return RemoteReceiptRepository(ref.watch(apiClientProvider), store);
});

final catalogStockRepositoryProvider = Provider<CatalogStockRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoCatalogStockRepository(store);
  return RemoteCatalogStockRepository(ref.watch(apiClientProvider), store);
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoReportRepository(store);
  return RemoteReportRepository(ref.watch(apiClientProvider), store);
});

final diagnosisRepositoryProvider = Provider<DiagnosisRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoDiagnosisRepository(store);
  return RemoteDiagnosisRepository(ref.watch(apiClientProvider), store);
});

final aiChatRepositoryProvider = Provider<AiChatRepository>((ref) {
  final store = ref.watch(demoLocalStoreProvider);
  if (useDemoMode) return DemoAiChatRepository(store);
  return RemoteAiChatRepository(ref.watch(apiClientProvider), store);
});

// ---------------------------------------------------------------------------
// 2. State Terpadu Demo (dikelola Riverpod Notifier, hanya memanggil Repository)
// ---------------------------------------------------------------------------

class BussnAppState {
  const BussnAppState({
    required this.auth,
    required this.profile,
    required this.preferences,
    required this.transactions,
    required this.todaySalesTotal,
    required this.products,
    required this.stockItems,
    required this.diagnosis,
    required this.actionPlans,
    required this.growthPlan,
    required this.reports,
    required this.chatMessages,
    this.isTypingChat = false,
  });

  final AuthStateData auth;
  final BusinessProfileData profile;
  final AppPreferencesData preferences;
  final List<AppTransaction> transactions;
  final int todaySalesTotal;
  final List<ProductItemData> products;
  final List<StockItemData> stockItems;
  final DiagnosisScenarioSnapshot diagnosis;
  final List<ActionPlanData> actionPlans;
  final GrowthPlanData growthPlan;
  final List<ReportPeriodSample> reports;
  final List<ChatMessageData> chatMessages;
  final bool isTypingChat;

  ReportPeriodSample reportFor(String periodId) => reports.firstWhere(
        (r) => r.id == periodId,
        orElse: () => reports.first,
      );

  BussnAppState copyWith({
    AuthStateData? auth,
    BusinessProfileData? profile,
    AppPreferencesData? preferences,
    List<AppTransaction>? transactions,
    int? todaySalesTotal,
    List<ProductItemData>? products,
    List<StockItemData>? stockItems,
    DiagnosisScenarioSnapshot? diagnosis,
    List<ActionPlanData>? actionPlans,
    GrowthPlanData? growthPlan,
    List<ReportPeriodSample>? reports,
    List<ChatMessageData>? chatMessages,
    bool? isTypingChat,
  }) {
    return BussnAppState(
      auth: auth ?? this.auth,
      profile: profile ?? this.profile,
      preferences: preferences ?? this.preferences,
      transactions: transactions ?? this.transactions,
      todaySalesTotal: todaySalesTotal ?? this.todaySalesTotal,
      products: products ?? this.products,
      stockItems: stockItems ?? this.stockItems,
      diagnosis: diagnosis ?? this.diagnosis,
      actionPlans: actionPlans ?? this.actionPlans,
      growthPlan: growthPlan ?? this.growthPlan,
      reports: reports ?? this.reports,
      chatMessages: chatMessages ?? this.chatMessages,
      isTypingChat: isTypingChat ?? this.isTypingChat,
    );
  }
}

class BussnAppController extends Notifier<BussnAppState> {
  @override
  BussnAppState build() {
    // Sinkron awal dari nilai bawaan agar frame pertama bebas flicker,
    // lalu langsung sinkronisasi penuh lewat antarmuka repository.
    final seed = ref.read(demoLocalStoreProvider);
    final initial = BussnAppState(
      auth: seed.auth,
      profile: seed.profile,
      preferences: seed.preferences,
      transactions: List<AppTransaction>.unmodifiable(seed.transactions),
      todaySalesTotal: seed.computeTodaySalesTotal(),
      products: List<ProductItemData>.unmodifiable(seed.products),
      stockItems: List<StockItemData>.unmodifiable(seed.stockItems),
      diagnosis: _syncDiagnosis(seed.preferences.scenario),
      actionPlans: List<ActionPlanData>.unmodifiable(seed.actionPlans),
      growthPlan: seed.growthPlan,
      reports: BussnDummyData4A.periods,
      chatMessages: List<ChatMessageData>.unmodifiable(seed.chatMessages),
    );
    Future.microtask(refreshAll);
    return initial;
  }

  DiagnosisScenarioSnapshot _syncDiagnosis(DemoScenario scenario) {
    // Nilai pembuka sementara sebelum refreshAll memanggil diagnosisRepository.
    return DiagnosisScenarioSnapshot(
      scenario: scenario,
      score: BussnDummy.homeScore,
      scoreSummary: BussnDummy.homeScoreSummary,
      streakLabel: BussnDummy.homeStreakDays,
      streakNote: BussnDummy.homeStreakNote,
      confidence: BussnDummyData4B.diagnosisConfidence,
      indicators: BussnDummyData4B.sevenIndicators,
      bepRevenueText: BussnDummyData4B.bepRevenueText,
      bepUnitsText: BussnDummyData4B.bepUnitsText,
      bepNote: BussnDummyData4B.bepNote,
      problems: BussnDummy.homeTopProblems,
      growthUnlocked: scenario == DemoScenario.bulan3,
      growthUnlockReason: '',
    );
  }

  Future<void> refreshAll() async {
    final authRepo = ref.read(authProfileRepositoryProvider);
    final txRepo = ref.read(transactionRepositoryProvider);
    final catRepo = ref.read(catalogStockRepositoryProvider);
    final repRepo = ref.read(reportRepositoryProvider);
    final diagRepo = ref.read(diagnosisRepositoryProvider);
    final chatRepo = ref.read(aiChatRepositoryProvider);

    final auth = await authRepo.loadAuth();
    final profile = await authRepo.loadProfile();
    final prefs = await authRepo.loadPreferences();
    final txs = await txRepo.getTransactions();
    final todaySales = await txRepo.getTodaySalesTotal();
    final products = await catRepo.getProducts();
    final stock = await catRepo.getStockItems();
    final diag = await diagRepo.getDiagnosis(prefs.scenario);
    final actions = await diagRepo.getActionPlans();
    final growth = await diagRepo.getGrowthPlan();
    final reports = await repRepo.getAllPeriods();
    final chat = await chatRepo.getMessages();

    state = state.copyWith(
      auth: auth,
      profile: profile,
      preferences: prefs,
      transactions: txs,
      todaySalesTotal: todaySales,
      products: products,
      stockItems: stock,
      diagnosis: diag,
      actionPlans: actions,
      growthPlan: growth,
      reports: reports,
      chatMessages: chat,
    );
  }

  // --- Auth & Profil ---

  Future<AuthActionResult> login({
    required String email,
    required String password,
  }) async {
    final res = await ref
        .read(authProfileRepositoryProvider)
        .login(email: email, password: password);
    await refreshAll();
    return res;
  }

  Future<AuthActionResult> register({
    required String name,
    required String email,
    required String password,
    required bool aiConsent,
  }) async {
    final res = await ref.read(authProfileRepositoryProvider).register(
          name: name,
          email: email,
          password: password,
          aiConsent: aiConsent,
        );
    await refreshAll();
    return res;
  }

  Future<void> logout() async {
    await ref.read(authProfileRepositoryProvider).logout();
    await refreshAll();
  }

  Future<void> deleteAccount() async {
    await ref.read(authProfileRepositoryProvider).deleteAccount();
    await refreshAll();
  }

  Future<void> saveProfile(
    BusinessProfileData profile, {
    bool markSetupComplete = true,
  }) async {
    await ref
        .read(authProfileRepositoryProvider)
        .saveProfile(profile, markSetupComplete: markSetupComplete);
    await refreshAll();
  }

  Future<void> setAiConsent(bool enabled) async {
    await ref.read(authProfileRepositoryProvider).setAiConsent(enabled);
    await refreshAll();
  }

  Future<void> setReduceMotion(bool enabled) async {
    await ref.read(authProfileRepositoryProvider).setReduceMotion(enabled);
    await refreshAll();
  }

  Future<void> setOfflinePreview(bool enabled) async {
    await ref.read(authProfileRepositoryProvider).setOfflinePreview(enabled);
    await refreshAll();
  }

  Future<void> setScenario(DemoScenario scenario) async {
    await ref.read(authProfileRepositoryProvider).setScenario(scenario);
    await refreshAll();
  }

  Future<void> toggleDayOneStep(int stepIndex) async {
    await ref.read(authProfileRepositoryProvider).toggleDayOneStep(stepIndex);
    await refreshAll();
  }

  Future<void> resetDemoData() async {
    await ref.read(authProfileRepositoryProvider).resetDemoData();
    await refreshAll();
  }

  // --- Transaksi, Penjualan Cepat, Pengeluaran, Rekap, CSV ---

  Future<AppTransaction> addTransaction(AppTransaction tx) async {
    final saved = await ref.read(transactionRepositoryProvider).addTransaction(tx);
    await refreshAll();
    return saved;
  }

  Future<AppTransaction> updateTransaction(AppTransaction tx) async {
    final saved =
        await ref.read(transactionRepositoryProvider).updateTransaction(tx);
    await refreshAll();
    return saved;
  }

  Future<void> deleteTransaction(String id) async {
    // Hapus optimistis secara sinkron agar Dismissible langsung lepas dari tree pada frame yang sama.
    state = state.copyWith(
      transactions: state.transactions.where((t) => t.id != id).toList(),
    );
    await ref.read(transactionRepositoryProvider).deleteTransaction(id);
    await refreshAll();
  }

  Future<void> restoreTransaction(AppTransaction tx, int index) async {
    await ref
        .read(transactionRepositoryProvider)
        .restoreTransaction(tx, index);
    await refreshAll();
  }

  Future<int> bulkUpdateTag(Set<String> ids, String tag) async {
    final count =
        await ref.read(transactionRepositoryProvider).bulkUpdateTag(ids, tag);
    await refreshAll();
    return count;
  }

  Future<DailyRecapSummary> previewDailyRecap(int enteredTotal) {
    return ref.read(transactionRepositoryProvider).previewDailyRecap(enteredTotal);
  }

  Future<AppTransaction> saveDailyRecap({
    required int enteredTotal,
    required String dayLabel,
    required String channel,
    required String note,
  }) async {
    final tx = await ref.read(transactionRepositoryProvider).saveDailyRecap(
          enteredTotal: enteredTotal,
          dayLabel: dayLabel,
          channel: channel,
          note: note,
        );
    await refreshAll();
    return tx;
  }

  Future<int> commitCsvImport() async {
    final count =
        await ref.read(transactionRepositoryProvider).commitCsvImport();
    await refreshAll();
    return count;
  }

  // --- Struk OCR & Stok ---

  Future<ReceiptOcrResult> scanReceipt({bool blurry = false}) {
    return ref.read(receiptRepositoryProvider).scanReceipt(blurry: blurry);
  }

  Future<ReceiptSaveOutcome> confirmAndSaveReceipt({
    required String storeName,
    required String dateText,
    required int totalAmount,
    required String categoryCode,
    required String categoryName,
    required String tag,
    required List<ReceiptLine> items,
  }) async {
    final outcome = await ref.read(receiptRepositoryProvider).confirmAndSaveReceipt(
          storeName: storeName,
          dateText: dateText,
          totalAmount: totalAmount,
          categoryCode: categoryCode,
          categoryName: categoryName,
          tag: tag,
          items: items,
        );
    await refreshAll();
    return outcome;
  }

  // --- Katalog & Resep ---

  Future<ProductItemData> saveProduct(ProductItemData product) async {
    final saved =
        await ref.read(catalogStockRepositoryProvider).saveProduct(product);
    await refreshAll();
    return saved;
  }

  Future<void> deleteProduct(String id) async {
    await ref.read(catalogStockRepositoryProvider).deleteProduct(id);
    await refreshAll();
  }

  Future<StockItemData> adjustStock(String itemId, double deltaQty) async {
    final updated = await ref
        .read(catalogStockRepositoryProvider)
        .adjustStock(itemId, deltaQty);
    await refreshAll();
    return updated;
  }

  // --- Laporan & PDF ---

  Future<ReportPeriodSample> loadCustomRangeReport(
    DateTime start,
    DateTime end,
  ) {
    return ref.read(reportRepositoryProvider).getCustomRangeReport(start, end);
  }

  Future<PdfExportOutcome> exportPdf(String periodId) {
    return ref.read(reportRepositoryProvider).exportPdf(periodId);
  }

  // --- Diagnosis, Action Plan, Growth ---

  Future<ActionPlanData> addActionFromProblem(ProblemSample problem) async {
    final created =
        await ref.read(diagnosisRepositoryProvider).addActionFromProblem(problem);
    await refreshAll();
    return created;
  }

  Future<ActionPlanData> updateActionStatus(
    String id,
    ActionStatus nextStatus,
  ) async {
    final updated = await ref
        .read(diagnosisRepositoryProvider)
        .updateActionStatus(id, nextStatus);
    await refreshAll();
    return updated;
  }

  Future<void> saveGrowthPlan(GrowthPlanData plan) async {
    await ref.read(diagnosisRepositoryProvider).saveGrowthPlan(plan);
    await refreshAll();
  }

  Future<CapitalProjectionResult> previewCapitalProjection({
    required String goalId,
    required int minInvestRp,
    required int maxInvestRp,
    required int workingCapitalMonths,
    bool isMarginThinOrDeclining = false,
  }) {
    return ref.read(diagnosisRepositoryProvider).previewCapitalProjection(
          goalId: goalId,
          minInvestRp: minInvestRp,
          maxInvestRp: maxInvestRp,
          workingCapitalMonths: workingCapitalMonths,
          isMarginThinOrDeclining: isMarginThinOrDeclining,
        );
  }

  Future<void> markAnomaly(String anomalyId, AnomalyFeedback feedback) {
    return ref
        .read(diagnosisRepositoryProvider)
        .markAnomaly(anomalyId, feedback);
  }

  // --- Chat AI ---

  Future<void> sendChatMessage(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || state.isTypingChat) return;

    // Tampilkan gelembung pengguna & indikator mengetik segera
    state = state.copyWith(
      chatMessages: [
        ...state.chatMessages,
        ChatMessageData(isUser: true, text: trimmed),
      ],
      isTypingChat: true,
    );

    final updated = await ref
        .read(aiChatRepositoryProvider)
        .sendMessage(trimmed, scenario: state.preferences.scenario);

    state = state.copyWith(
      chatMessages: updated,
      isTypingChat: false,
    );
  }

  Future<void> clearChatHistory() async {
    await ref.read(aiChatRepositoryProvider).clearMessages();
    await refreshAll();
  }
}

final bussnAppProvider =
    NotifierProvider<BussnAppController, BussnAppState>(BussnAppController.new);
