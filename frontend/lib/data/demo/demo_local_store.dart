import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/app_models.dart';
import '../dummy.dart';

/// Penyimpanan demo lokal berbasis SharedPreferences (JSON).
/// Semua hitungan sederhana di kelas ini diberi tanda `DEMO: diganti server`
/// agar tim backend dapat menggantinya secara bersih di lapisan repository.
class DemoLocalStore {
  DemoLocalStore({SharedPreferences? initialPrefs}) : _prefs = initialPrefs {
    _loadDefaultSeed();
  }

  static const String storageKey = 'bussnapp_demo_state_v1';

  SharedPreferences? _prefs;
  bool _hydrated = false;

  late AuthStateData auth;
  late BusinessProfileData profile;
  late AppPreferencesData preferences;
  late List<AppTransaction> transactions;
  late List<ProductItemData> products;
  late List<StockItemData> stockItems;
  late List<ActionPlanData> actionPlans;
  late GrowthPlanData growthPlan;
  late List<ChatMessageData> chatMessages;
  bool csvImported = false;

  /// Memuat data tersimpan dari SharedPreferences (dipanggil sekali saat startup).
  Future<void> hydrate() async {
    if (_hydrated) return;
    _hydrated = true;
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final raw = _prefs?.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _applyFromJson(decoded);
      }
    } catch (_) {
      // Bila storage belum siap/korup (mis. unit test tanpa plugin), pakai seed bawaan.
    }
  }

  Future<void> persist() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final payload = jsonEncode(_toJson());
      await _prefs?.setString(storageKey, payload);
    } catch (_) {
      // Tetap jalan di memori bila SharedPreferences tidak tersedia di environment test.
    }
  }

  Future<void> resetToDefault({bool keepLoggedIn = true}) async {
    _loadDefaultSeed(loggedIn: keepLoggedIn);
    await persist();
  }

  void _loadDefaultSeed({bool loggedIn = false}) {
    auth = AuthStateData(
      name: BussnDummy.sampleUserName,
      email: BussnDummy.sampleEmail,
      password: 'usahamaju2026',
      isLoggedIn: loggedIn,
      hasCompletedSetup: true,
      failedAttempts: 0,
      isLocked: false,
    );

    profile = const BusinessProfileData(
      businessName: BussnDummy.sampleBusinessName,
      handle: BussnDummyData4C.profileHandle,
      category: 'Makanan & Minuman',
      duration: '1–2 Tahun',
      employeeCount: '2–5 orang',
      nibStatus: 'Sudah punya NIB',
      separationStatus: 'Sudah terpisah di 2 rekening',
      initialCash: 4470000,
      initialCapital: 15480000,
      initialAsset: 9700000,
      hasDebt: false,
      lenderName: 'Koperasi UMKM Setempat',
      initialDebt: 1350000,
      monthlyInstallment: 450000,
      initialStockValue: 2880000,
      monthlyRevenueLabel: BussnDummyData4C.profileMonthlyRevenue,
    );

    preferences = const AppPreferencesData(
      aiConsentEnabled: true,
      reduceMotion: false,
      offlinePreview: false,
      scenario: DemoScenario.minggu3,
      completedDayOneSteps: <int>[],
    );

    transactions = [
      const AppTransaction(
        id: 'tx_1',
        title: 'Toko Bahan Jaya Samarinda',
        subtitle: 'Bahan Baku • Foto Struk',
        dateText: 'Hari ini • 09:42',
        amount: 395000,
        isIncome: false,
        categoryCode: 'bahan_baku',
        tag: 'usaha',
        sourceLabel: 'Foto Struk',
        isToday: true,
      ),
      const AppTransaction(
        id: 'tx_2',
        title: 'Penjualan Kopi Susu & Es Teh',
        subtitle: 'Penjualan Cepat • QRIS',
        dateText: 'Hari ini • 11:20',
        amount: 215000,
        isIncome: true,
        categoryCode: 'penjualan',
        tag: 'usaha',
        sourceLabel: 'Penjualan Cepat',
        isToday: true,
      ),
      const AppTransaction(
        id: 'tx_3',
        title: 'TRF MASUK PELANGGAN KEDAI',
        subtitle: 'Impor Mutasi CSV',
        dateText: 'Hari ini • 14:15',
        amount: 270000,
        isIncome: true,
        categoryCode: 'penjualan',
        tag: 'belum_ditag',
        sourceLabel: 'Impor CSV',
        isToday: true,
      ),
      const AppTransaction(
        id: 'tx_4',
        title: 'DEBIT TOKO BAHAN JAYA',
        subtitle: 'Impor Mutasi CSV',
        dateText: 'Kemarin • 16:40',
        amount: 140000,
        isIncome: false,
        categoryCode: 'bahan_baku',
        tag: 'belum_ditag',
        sourceLabel: 'Impor CSV',
      ),
      const AppTransaction(
        id: 'tx_5',
        title: 'MINIMARKET SAMARINDA',
        subtitle: 'Impor Mutasi CSV',
        dateText: 'Kemarin • 19:10',
        amount: 68000,
        isIncome: false,
        categoryCode: 'lain_lain',
        tag: 'belum_ditag',
        sourceLabel: 'Impor CSV',
      ),
      const AppTransaction(
        id: 'tx_6',
        title: 'Makan siang keluarga',
        subtitle: 'Pengeluaran pribadi',
        dateText: '22 Des 2026 • 13:05',
        amount: 35000,
        isIncome: false,
        categoryCode: 'pribadi',
        tag: 'pribadi',
        sourceLabel: 'Manual',
      ),
    ];

    products = const [
      ProductItemData(
        id: 'prd_1',
        name: 'Es Kopi Susu Gula Aren',
        category: 'Minuman Kopi',
        sellPrice: 18000,
        packagingCost: 1200,
        demoHppOverride: 9200,
        ingredients: [
          RecipeIngredientData(name: 'Espresso House Blend', qty: '30', unit: 'ml', costEstimate: 3000),
          RecipeIngredientData(name: 'Susu UHT Full Cream', qty: '120', unit: 'ml', costEstimate: 2800),
          RecipeIngredientData(name: 'Sirup Gula Aren', qty: '25', unit: 'ml', costEstimate: 2200),
          RecipeIngredientData(name: 'Cup 16oz + Tutup', qty: '1', unit: 'pcs', costEstimate: 1200),
        ],
      ),
      ProductItemData(
        id: 'prd_2',
        name: 'Es Teh Melati Jumbo',
        category: 'Minuman Teh',
        sellPrice: 10000,
        packagingCost: 900,
        demoHppOverride: 4100,
        ingredients: [
          RecipeIngredientData(name: 'Teh Melati Premium', qty: '8', unit: 'gr', costEstimate: 1200),
          RecipeIngredientData(name: 'Gula Pasir', qty: '25', unit: 'gr', costEstimate: 800),
          RecipeIngredientData(name: 'Es Batu Kristal', qty: '150', unit: 'gr', costEstimate: 1200),
          RecipeIngredientData(name: 'Cup 22oz + Tutup', qty: '1', unit: 'pcs', costEstimate: 900),
        ],
      ),
      ProductItemData(
        id: 'prd_3',
        name: 'Matcha Latte Creamy',
        category: 'Non-Kopi',
        sellPrice: 20000,
        packagingCost: 1200,
        demoHppOverride: 16600,
        ingredients: [
          RecipeIngredientData(name: 'Bubuk Matcha Ceremonial', qty: '12', unit: 'gr', costEstimate: 12000),
          RecipeIngredientData(name: 'Susu UHT Full Cream', qty: '140', unit: 'ml', costEstimate: 3400),
          RecipeIngredientData(name: 'Cup 16oz + Tutup', qty: '1', unit: 'pcs', costEstimate: 1200),
        ],
      ),
      ProductItemData(
        id: 'prd_4',
        name: 'Roti Bakar Cokelat Keju',
        category: 'Camilan',
        sellPrice: 15000,
        packagingCost: 1000,
        demoHppOverride: 12400,
        ingredients: [
          RecipeIngredientData(name: 'Roti Tawar Tebal', qty: '2', unit: 'lembar', costEstimate: 4400),
          RecipeIngredientData(name: 'Meses Cokelat', qty: '20', unit: 'gr', costEstimate: 3200),
          RecipeIngredientData(name: 'Keju Cheddar Parut', qty: '25', unit: 'gr', costEstimate: 3800),
        ],
      ),
      ProductItemData(
        id: 'prd_5',
        name: 'Es Cokelat Klasik (Baru)',
        category: 'Non-Kopi',
        sellPrice: 16000,
        packagingCost: 1200,
        ingredients: [],
      ),
    ];

    stockItems = const [
      StockItemData(
        id: 'stk_1',
        name: 'Susu UHT Full Cream 1 L',
        quantity: 4,
        unit: 'kotak',
        minThreshold: 6,
        lastPriceText: 'Rp18.000 / kotak',
      ),
      StockItemData(
        id: 'stk_2',
        name: 'Cup 16oz + Tutup',
        quantity: 45,
        unit: 'pcs',
        minThreshold: 80,
        lastPriceText: 'Rp470 / pcs',
      ),
      StockItemData(
        id: 'stk_3',
        name: 'Es Batu Kristal',
        quantity: -2,
        unit: 'kg',
        minThreshold: 5,
        lastPriceText: 'Rp4.000 / kg',
      ),
      StockItemData(
        id: 'stk_4',
        name: 'Gula Pasir',
        quantity: 12,
        unit: 'kg',
        minThreshold: 5,
        lastPriceText: 'Rp17.000 / kg',
      ),
      StockItemData(
        id: 'stk_5',
        name: 'Teh Melati Premium',
        quantity: 2.4,
        unit: 'kg',
        minThreshold: 1,
        lastPriceText: 'Rp65.000 / kg',
      ),
      StockItemData(
        id: 'stk_6',
        name: 'Sirup Gula Aren',
        quantity: 6,
        unit: 'botol',
        minThreshold: 3,
        lastPriceText: 'Rp32.000 / botol',
      ),
    ];

    actionPlans = const [
      ActionPlanData(
        id: 'act_1',
        title: 'Pisahkan rekening usaha & tandai transaksi pribadi',
        targetDate: 'Target: 31 Des 2026',
        status: ActionStatus.sedangJalan,
        isPriority: true,
        verifiedByData: false,
        iconKey: 'wallet',
      ),
      ActionPlanData(
        id: 'act_2',
        title: 'Cek ulang resep Matcha Latte (margin 17%)',
        targetDate: 'Target: 3 Jan 2027',
        status: ActionStatus.belumMulai,
        isPriority: true,
        verifiedByData: false,
        iconKey: 'cafe',
      ),
      ActionPlanData(
        id: 'act_3',
        title: 'Foto 6 struk belanja bahan untuk arsip',
        targetDate: 'Target: 7 Jan 2027',
        status: ActionStatus.sedangJalan,
        isPriority: false,
        verifiedByData: false,
        iconKey: 'scan',
      ),
      ActionPlanData(
        id: 'act_4',
        title: 'Rapikan stok minus Es Batu Kristal (-2 kg)',
        targetDate: 'Target: 26 Des 2026',
        status: ActionStatus.selesai,
        isPriority: false,
        verifiedByData: true,
        iconKey: 'stock',
      ),
      ActionPlanData(
        id: 'act_5',
        title: 'Tinjau laporan Laba Rugi akhir bulan',
        targetDate: 'Target: 2 Jan 2027',
        status: ActionStatus.belumMulai,
        isPriority: false,
        verifiedByData: false,
        iconKey: 'chart',
      ),
    ];

    growthPlan = GrowthPlanData(
      goalId: BussnDummyData4B.growthGoals.first.id,
      capitalRange: BussnDummyData4B.growthCapitalRanges[1],
      savedAtText: null,
    );

    chatMessages = <ChatMessageData>[];
    csvImported = false;
  }

  // DEMO: diganti server (total penjualan usaha hari ini dari daftar transaksi lokal)
  int computeTodaySalesTotal() {
    return transactions
        .where((tx) => tx.isIncome && tx.isToday && tx.tag != 'pribadi')
        .fold<int>(0, (sum, tx) => sum + tx.amount);
  }

  // DEMO: diganti server (delta pemasukan & pengeluaran tambahan dibanding seed awal)
  int computeAddedBusinessIncome() {
    const baseIds = {'tx_1', 'tx_2', 'tx_3', 'tx_4', 'tx_5', 'tx_6'};
    return transactions
        .where((tx) => tx.isIncome && tx.tag != 'pribadi' && !baseIds.contains(tx.id))
        .fold<int>(0, (sum, tx) => sum + tx.amount);
  }

  // DEMO: diganti server
  int computeAddedBusinessExpense() {
    const baseIds = {'tx_1', 'tx_2', 'tx_3', 'tx_4', 'tx_5', 'tx_6'};
    return transactions
        .where((tx) => !tx.isIncome && tx.tag != 'pribadi' && !baseIds.contains(tx.id))
        .fold<int>(0, (sum, tx) => sum + tx.amount);
  }

  // DEMO: diganti server (jumlah pengeluaran pribadi tambahan)
  int computeAddedPrivateExpense() {
    const baseIds = {'tx_1', 'tx_2', 'tx_3', 'tx_4', 'tx_5', 'tx_6'};
    return transactions
        .where((tx) => !tx.isIncome && tx.tag == 'pribadi' && !baseIds.contains(tx.id))
        .fold<int>(0, (sum, tx) => sum + tx.amount);
  }

  Map<String, dynamic> _toJson() => {
        'auth': auth.toJson(),
        'profile': profile.toJson(),
        'preferences': preferences.toJson(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'products': products.map((e) => e.toJson()).toList(),
        'stockItems': stockItems.map((e) => e.toJson()).toList(),
        'actionPlans': actionPlans.map((e) => e.toJson()).toList(),
        'growthPlan': growthPlan.toJson(),
        'chatMessages': chatMessages.map((e) => e.toJson()).toList(),
        'csvImported': csvImported,
      };

  void _applyFromJson(Map<String, dynamic> json) {
    if (json['auth'] is Map<String, dynamic>) {
      auth = AuthStateData.fromJson(json['auth'] as Map<String, dynamic>);
    }
    if (json['profile'] is Map<String, dynamic>) {
      profile =
          BusinessProfileData.fromJson(json['profile'] as Map<String, dynamic>);
    }
    if (json['preferences'] is Map<String, dynamic>) {
      preferences = AppPreferencesData.fromJson(
        json['preferences'] as Map<String, dynamic>,
      );
    }
    if (json['transactions'] is List<dynamic>) {
      transactions = (json['transactions'] as List<dynamic>)
          .map((e) => AppTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['products'] is List<dynamic>) {
      products = (json['products'] as List<dynamic>)
          .map((e) => ProductItemData.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['stockItems'] is List<dynamic>) {
      stockItems = (json['stockItems'] as List<dynamic>)
          .map((e) => StockItemData.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['actionPlans'] is List<dynamic>) {
      actionPlans = (json['actionPlans'] as List<dynamic>)
          .map((e) => ActionPlanData.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (json['growthPlan'] is Map<String, dynamic>) {
      growthPlan = GrowthPlanData.fromJson(
        json['growthPlan'] as Map<String, dynamic>,
      );
    }
    if (json['chatMessages'] is List<dynamic>) {
      chatMessages = (json['chatMessages'] as List<dynamic>)
          .map((e) => ChatMessageData.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    csvImported = (json['csvImported'] as bool?) ?? false;
  }
}
