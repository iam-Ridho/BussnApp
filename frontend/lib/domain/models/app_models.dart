import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import '../../data/dummy.dart';

/// 3 skenario skor tetap sesuai TASK_5.md (tanpa rumus skor kustom).
enum DemoScenario {
  hariPertama('hari_pertama', 'Hari pertama', 'Baru mulai mencatat'),
  minggu3('minggu_3', 'Minggu 3', '28 hari data • Cukup Siap'),
  bulan3('bulan_3', 'Bulan 3', '90 hari data • Siap Berkembang');

  const DemoScenario(this.code, this.label, this.subtitle);

  final String code;
  final String label;
  final String subtitle;

  static DemoScenario fromCode(String? code) {
    for (final s in DemoScenario.values) {
      if (s.code == code) return s;
    }
    return DemoScenario.minggu3;
  }
}

/// Formatter angka Rupiah Indonesia (tanpa desimal, pemisah ribuan titik).
String formatRupiah(
  int amount, {
  bool withPrefix = true,
  bool signed = false,
  bool isIncome = true,
}) {
  final isNeg = amount < 0;
  final absVal = amount.abs();
  final raw = absVal.toString();
  final buf = StringBuffer();
  for (int i = 0; i < raw.length; i++) {
    final posFromRight = raw.length - i;
    buf.write(raw[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buf.write('.');
    }
  }
  final prefix = withPrefix ? 'Rp' : '';
  if (signed) {
    final sign = isNeg ? '-' : (isIncome ? '+' : '-');
    return '$sign$prefix$buf';
  }
  return isNeg ? '-$prefix$buf' : '$prefix$buf';
}

/// Parser input Rupiah ("Rp395.000" / "150.000" -> 395000 / 150000).
int parseRupiah(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return 0;
  return int.tryParse(digits) ?? 0;
}

class AuthStateData {
  const AuthStateData({
    required this.name,
    required this.email,
    required this.password,
    required this.isLoggedIn,
    required this.hasCompletedSetup,
    required this.failedAttempts,
    required this.isLocked,
  });

  final String name;
  final String email;
  final String password;
  final bool isLoggedIn;
  final bool hasCompletedSetup;
  final int failedAttempts;
  final bool isLocked;

  AuthStateData copyWith({
    String? name,
    String? email,
    String? password,
    bool? isLoggedIn,
    bool? hasCompletedSetup,
    int? failedAttempts,
    bool? isLocked,
  }) {
    return AuthStateData(
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      isLocked: isLocked ?? this.isLocked,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'password': password,
        'isLoggedIn': isLoggedIn,
        'hasCompletedSetup': hasCompletedSetup,
        'failedAttempts': failedAttempts,
        'isLocked': isLocked,
      };

  factory AuthStateData.fromJson(Map<String, dynamic> json) => AuthStateData(
        name: (json['name'] as String?) ?? BussnDummy.sampleUserName,
        email: (json['email'] as String?) ?? BussnDummy.sampleEmail,
        password: (json['password'] as String?) ?? 'usahamaju2026',
        isLoggedIn: (json['isLoggedIn'] as bool?) ?? false,
        hasCompletedSetup: (json['hasCompletedSetup'] as bool?) ?? true,
        failedAttempts: (json['failedAttempts'] as int?) ?? 0,
        isLocked: (json['isLocked'] as bool?) ?? false,
      );
}

class AuthActionResult {
  const AuthActionResult({
    required this.success,
    this.errorMessage,
    this.locked = false,
    this.needsSetup = false,
  });

  final bool success;
  final String? errorMessage;
  final bool locked;
  final bool needsSetup;
}

class BusinessProfileData {
  const BusinessProfileData({
    required this.businessName,
    required this.handle,
    required this.category,
    required this.duration,
    required this.employeeCount,
    required this.nibStatus,
    required this.separationStatus,
    required this.initialCash,
    required this.initialCapital,
    required this.initialAsset,
    required this.hasDebt,
    required this.lenderName,
    required this.initialDebt,
    required this.monthlyInstallment,
    required this.initialStockValue,
    required this.monthlyRevenueLabel,
  });

  final String businessName;
  final String handle;
  final String category;
  final String duration;
  final String employeeCount;
  final String nibStatus;
  final String separationStatus;
  final int initialCash;
  final int initialCapital;
  final int initialAsset;
  final bool hasDebt;
  final String lenderName;
  final int initialDebt;
  final int monthlyInstallment;
  final int initialStockValue;
  final String monthlyRevenueLabel;

  BusinessProfileData copyWith({
    String? businessName,
    String? handle,
    String? category,
    String? duration,
    String? employeeCount,
    String? nibStatus,
    String? separationStatus,
    int? initialCash,
    int? initialCapital,
    int? initialAsset,
    bool? hasDebt,
    String? lenderName,
    int? initialDebt,
    int? monthlyInstallment,
    int? initialStockValue,
    String? monthlyRevenueLabel,
  }) {
    return BusinessProfileData(
      businessName: businessName ?? this.businessName,
      handle: handle ?? this.handle,
      category: category ?? this.category,
      duration: duration ?? this.duration,
      employeeCount: employeeCount ?? this.employeeCount,
      nibStatus: nibStatus ?? this.nibStatus,
      separationStatus: separationStatus ?? this.separationStatus,
      initialCash: initialCash ?? this.initialCash,
      initialCapital: initialCapital ?? this.initialCapital,
      initialAsset: initialAsset ?? this.initialAsset,
      hasDebt: hasDebt ?? this.hasDebt,
      lenderName: lenderName ?? this.lenderName,
      initialDebt: initialDebt ?? this.initialDebt,
      monthlyInstallment: monthlyInstallment ?? this.monthlyInstallment,
      initialStockValue: initialStockValue ?? this.initialStockValue,
      monthlyRevenueLabel: monthlyRevenueLabel ?? this.monthlyRevenueLabel,
    );
  }

  Map<String, dynamic> toJson() => {
        'businessName': businessName,
        'handle': handle,
        'category': category,
        'duration': duration,
        'employeeCount': employeeCount,
        'nibStatus': nibStatus,
        'separationStatus': separationStatus,
        'initialCash': initialCash,
        'initialCapital': initialCapital,
        'initialAsset': initialAsset,
        'hasDebt': hasDebt,
        'lenderName': lenderName,
        'initialDebt': initialDebt,
        'monthlyInstallment': monthlyInstallment,
        'initialStockValue': initialStockValue,
        'monthlyRevenueLabel': monthlyRevenueLabel,
      };

  factory BusinessProfileData.fromJson(Map<String, dynamic> json) =>
      BusinessProfileData(
        businessName:
            (json['businessName'] as String?) ?? BussnDummy.sampleBusinessName,
        handle: (json['handle'] as String?) ?? BussnDummyData4C.profileHandle,
        category:
            (json['category'] as String?) ?? BussnDummy.businessCategories.first,
        duration:
            (json['duration'] as String?) ?? BussnDummy.businessDurations[1],
        employeeCount:
            (json['employeeCount'] as String?) ?? BussnDummy.employeeCounts[1],
        nibStatus: (json['nibStatus'] as String?) ?? BussnDummy.nibStatuses[1],
        separationStatus: (json['separationStatus'] as String?) ??
            BussnDummy.separationOptions[1],
        initialCash: (json['initialCash'] as int?) ?? 4470000,
        initialCapital: (json['initialCapital'] as int?) ?? 15480000,
        initialAsset: (json['initialAsset'] as int?) ?? 9700000,
        hasDebt: (json['hasDebt'] as bool?) ?? false,
        lenderName:
            (json['lenderName'] as String?) ?? 'Koperasi UMKM Setempat',
        initialDebt: (json['initialDebt'] as int?) ?? 1350000,
        monthlyInstallment: (json['monthlyInstallment'] as int?) ?? 450000,
        initialStockValue: (json['initialStockValue'] as int?) ?? 2880000,
        monthlyRevenueLabel: (json['monthlyRevenueLabel'] as String?) ??
            BussnDummyData4C.profileMonthlyRevenue,
      );
}

class AppPreferencesData {
  const AppPreferencesData({
    required this.aiConsentEnabled,
    required this.reduceMotion,
    required this.offlinePreview,
    required this.scenario,
    required this.completedDayOneSteps,
  });

  final bool aiConsentEnabled;
  final bool reduceMotion;
  final bool offlinePreview;
  final DemoScenario scenario;
  final List<int> completedDayOneSteps;

  AppPreferencesData copyWith({
    bool? aiConsentEnabled,
    bool? reduceMotion,
    bool? offlinePreview,
    DemoScenario? scenario,
    List<int>? completedDayOneSteps,
  }) {
    return AppPreferencesData(
      aiConsentEnabled: aiConsentEnabled ?? this.aiConsentEnabled,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      offlinePreview: offlinePreview ?? this.offlinePreview,
      scenario: scenario ?? this.scenario,
      completedDayOneSteps: completedDayOneSteps ?? this.completedDayOneSteps,
    );
  }

  Map<String, dynamic> toJson() => {
        'aiConsentEnabled': aiConsentEnabled,
        'reduceMotion': reduceMotion,
        'offlinePreview': offlinePreview,
        'scenario': scenario.code,
        'completedDayOneSteps': completedDayOneSteps,
      };

  factory AppPreferencesData.fromJson(Map<String, dynamic> json) =>
      AppPreferencesData(
        aiConsentEnabled: (json['aiConsentEnabled'] as bool?) ?? true,
        reduceMotion: (json['reduceMotion'] as bool?) ?? false,
        offlinePreview: (json['offlinePreview'] as bool?) ?? false,
        scenario: DemoScenario.fromCode(json['scenario'] as String?),
        completedDayOneSteps:
            ((json['completedDayOneSteps'] as List<dynamic>?) ?? const [])
                .map((e) => (e as num).toInt())
                .toList(),
      );
}

class AppTransaction {
  const AppTransaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.dateText,
    required this.amount,
    required this.isIncome,
    required this.categoryCode,
    required this.tag,
    required this.sourceLabel,
    this.isToday = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String dateText;
  final int amount;
  final bool isIncome;
  final String categoryCode;
  final String tag; // 'usaha', 'pribadi', 'belum_ditag'
  final String sourceLabel;
  final bool isToday;

  String get amountText =>
      formatRupiah(amount, signed: true, isIncome: isIncome);

  AppTransaction copyWith({
    String? title,
    String? subtitle,
    String? dateText,
    int? amount,
    bool? isIncome,
    String? categoryCode,
    String? tag,
    String? sourceLabel,
    bool? isToday,
  }) {
    return AppTransaction(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      dateText: dateText ?? this.dateText,
      amount: amount ?? this.amount,
      isIncome: isIncome ?? this.isIncome,
      categoryCode: categoryCode ?? this.categoryCode,
      tag: tag ?? this.tag,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      isToday: isToday ?? this.isToday,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'dateText': dateText,
        'amount': amount,
        'isIncome': isIncome,
        'categoryCode': categoryCode,
        'tag': tag,
        'sourceLabel': sourceLabel,
        'isToday': isToday,
      };

  factory AppTransaction.fromJson(Map<String, dynamic> json) => AppTransaction(
        id: json['id'] as String,
        title: json['title'] as String,
        subtitle: (json['subtitle'] as String?) ?? '',
        dateText: (json['dateText'] as String?) ?? 'Hari ini',
        amount: (json['amount'] as num).toInt(),
        isIncome: (json['isIncome'] as bool?) ?? false,
        categoryCode: (json['categoryCode'] as String?) ?? 'lain_lain',
        tag: (json['tag'] as String?) ?? 'usaha',
        sourceLabel: (json['sourceLabel'] as String?) ?? 'Manual',
        isToday: (json['isToday'] as bool?) ?? false,
      );
}

class ReceiptOcrResult {
  const ReceiptOcrResult({
    required this.storeName,
    required this.dateText,
    required this.totalAmount,
    required this.receiptCode,
    required this.paymentMethod,
    required this.items,
    required this.storeRagu,
    required this.dateRagu,
    required this.totalRagu,
    this.isBlurry = false,
  });

  final String storeName;
  final String dateText;
  final int totalAmount;
  final String receiptCode;
  final String paymentMethod;
  final List<ReceiptLine> items;
  final bool storeRagu;
  final bool dateRagu;
  final bool totalRagu;
  final bool isBlurry;
}

class ReceiptSaveOutcome {
  const ReceiptSaveOutcome({
    required this.transaction,
    required this.receipt,
    required this.updatedStockNames,
  });

  final AppTransaction transaction;
  final ReceiptSample receipt;
  final List<String> updatedStockNames;
}

class DailyRecapSummary {
  const DailyRecapSummary({
    required this.recordedToday,
    required this.diffToAdd,
  });

  final int recordedToday;
  final int diffToAdd;
}

class RecipeIngredientData {
  const RecipeIngredientData({
    required this.name,
    required this.qty,
    required this.unit,
    this.costEstimate = 1800,
  });

  final String name;
  final String qty;
  final String unit;
  final int costEstimate;

  Map<String, dynamic> toJson() => {
        'name': name,
        'qty': qty,
        'unit': unit,
        'costEstimate': costEstimate,
      };

  factory RecipeIngredientData.fromJson(Map<String, dynamic> json) =>
      RecipeIngredientData(
        name: json['name'] as String,
        qty: (json['qty'] as String?) ?? '1',
        unit: (json['unit'] as String?) ?? 'pcs',
        costEstimate: (json['costEstimate'] as num?)?.toInt() ?? 1800,
      );
}

class ProductItemData {
  const ProductItemData({
    required this.id,
    required this.name,
    required this.category,
    required this.sellPrice,
    required this.packagingCost,
    required this.ingredients,
    this.demoHppOverride,
  });

  final String id;
  final String name;
  final String category;
  final int sellPrice;
  final int packagingCost;
  final List<RecipeIngredientData> ingredients;
  final int? demoHppOverride;

  bool get hasRecipe => ingredients.isNotEmpty;

  // DEMO: diganti server (perhitungan HPP & margin sederhana dari resep)
  int get hpp {
    if (!hasRecipe) return 0;
    if (demoHppOverride != null) return demoHppOverride!;
    final ingSum = ingredients.fold<int>(0, (acc, e) => acc + e.costEstimate);
    return ingSum + packagingCost;
  }

  int get marginRp => hasRecipe ? (sellPrice - hpp) : 0;

  int get marginPercent {
    if (!hasRecipe || sellPrice <= 0) return 0;
    return ((marginRp / sellPrice) * 100).round();
  }

  bool get isLowMargin => hasRecipe && marginPercent < 20;

  String get sellPriceText => formatRupiah(sellPrice);
  String get hppText => hasRecipe ? formatRupiah(hpp) : 'Belum ada resep';
  String get marginRpText => hasRecipe ? formatRupiah(marginRp) : '-';
  String get marginPercentText => hasRecipe ? '$marginPercent%' : '-';

  ProductCatalogSample toCatalogSample() => ProductCatalogSample(
        id: id,
        name: name,
        category: category,
        sellPriceText: sellPriceText,
        hppText: hppText,
        marginRpText: marginRpText,
        marginPercentText: marginPercentText,
        isLowMargin: isLowMargin,
        hasRecipe: hasRecipe,
        ingredients: ingredients
            .map((e) => RecipeIngredientSample(e.name, e.qty, e.unit))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'sellPrice': sellPrice,
        'packagingCost': packagingCost,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'demoHppOverride': demoHppOverride,
      };

  factory ProductItemData.fromJson(Map<String, dynamic> json) => ProductItemData(
        id: json['id'] as String,
        name: json['name'] as String,
        category: (json['category'] as String?) ?? 'Minuman Kopi',
        sellPrice: (json['sellPrice'] as num).toInt(),
        packagingCost: (json['packagingCost'] as num?)?.toInt() ?? 1200,
        ingredients: ((json['ingredients'] as List<dynamic>?) ?? const [])
            .map(
              (e) => RecipeIngredientData.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
        demoHppOverride: (json['demoHppOverride'] as num?)?.toInt(),
      );
}

class StockItemData {
  const StockItemData({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.minThreshold,
    required this.lastPriceText,
  });

  final String id;
  final String name;
  final double quantity;
  final String unit;
  final double minThreshold;
  final String lastPriceText;

  // DEMO: diganti server (status stok sederhana)
  StockLevelStatus get status {
    if (quantity < 0) return StockLevelStatus.minus;
    if (quantity <= minThreshold) return StockLevelStatus.tipis;
    return StockLevelStatus.aman;
  }

  String _fmtNum(double v) {
    if (v == v.roundToDouble()) return v.round().toString();
    return v.toStringAsFixed(1).replaceAll('.', ',');
  }

  String get qtyText => '${_fmtNum(quantity)} $unit';

  String get minText => status == StockLevelStatus.minus
      ? 'Stok minus • periksa catatan'
      : 'Batas tipis: ${_fmtNum(minThreshold)} $unit';

  StockItemSample toStockSample() => StockItemSample(
        name: name,
        qtyText: qtyText,
        minText: minText,
        lastPriceText: lastPriceText,
        status: status,
      );

  StockItemData copyWith({double? quantity, String? lastPriceText}) =>
      StockItemData(
        id: id,
        name: name,
        quantity: quantity ?? this.quantity,
        unit: unit,
        minThreshold: minThreshold,
        lastPriceText: lastPriceText ?? this.lastPriceText,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'minThreshold': minThreshold,
        'lastPriceText': lastPriceText,
      };

  factory StockItemData.fromJson(Map<String, dynamic> json) => StockItemData(
        id: json['id'] as String,
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: (json['unit'] as String?) ?? 'pcs',
        minThreshold: (json['minThreshold'] as num).toDouble(),
        lastPriceText: (json['lastPriceText'] as String?) ?? '-',
      );
}

class ActionPlanData {
  const ActionPlanData({
    required this.id,
    required this.title,
    required this.targetDate,
    required this.status,
    required this.isPriority,
    required this.verifiedByData,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String targetDate;
  final ActionStatus status;
  final bool isPriority;
  final bool verifiedByData;
  final String iconKey;

  IconData get icon {
    switch (iconKey) {
      case 'wallet':
        return Icons.account_balance_wallet_outlined;
      case 'cafe':
        return Icons.local_cafe_outlined;
      case 'scan':
        return Icons.document_scanner_outlined;
      case 'stock':
        return Icons.inventory_2_outlined;
      case 'chart':
        return Icons.bar_chart_rounded;
      default:
        return Icons.flag_outlined;
    }
  }

  ActionSample toActionSample() => ActionSample(
        id: id,
        title: title,
        targetDate: targetDate,
        status: status,
        isPriority: isPriority,
        verifiedByData: verifiedByData,
        icon: icon,
      );

  ActionPlanData copyWith({
    ActionStatus? status,
    bool? verifiedByData,
  }) =>
      ActionPlanData(
        id: id,
        title: title,
        targetDate: targetDate,
        status: status ?? this.status,
        isPriority: isPriority,
        verifiedByData: verifiedByData ?? this.verifiedByData,
        iconKey: iconKey,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetDate': targetDate,
        'status': status.name,
        'isPriority': isPriority,
        'verifiedByData': verifiedByData,
        'iconKey': iconKey,
      };

  factory ActionPlanData.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;
    final parsedStatus = ActionStatus.values.firstWhere(
      (s) => s.name == rawStatus,
      orElse: () => ActionStatus.belumMulai,
    );
    return ActionPlanData(
      id: json['id'] as String,
      title: json['title'] as String,
      targetDate: (json['targetDate'] as String?) ?? 'Target: 14 hari',
      status: parsedStatus,
      isPriority: (json['isPriority'] as bool?) ?? false,
      verifiedByData: (json['verifiedByData'] as bool?) ?? false,
      iconKey: (json['iconKey'] as String?) ?? 'flag',
    );
  }
}

class GrowthPlanData {
  const GrowthPlanData({
    required this.goalId,
    required this.capitalRange,
    required this.savedAtText,
    this.minInvestRp = 10000000,
    this.maxInvestRp = 20000000,
    this.workingCapitalMonths = 1,
  });

  final String goalId;
  final String capitalRange;
  final String? savedAtText;
  final int minInvestRp;
  final int maxInvestRp;
  final int workingCapitalMonths; // 1 atau 2 bulan pengeluaran (PRD 2.3)

  GrowthPlanData copyWith({
    String? goalId,
    String? capitalRange,
    String? savedAtText,
    int? minInvestRp,
    int? maxInvestRp,
    int? workingCapitalMonths,
  }) =>
      GrowthPlanData(
        goalId: goalId ?? this.goalId,
        capitalRange: capitalRange ?? this.capitalRange,
        savedAtText: savedAtText ?? this.savedAtText,
        minInvestRp: minInvestRp ?? this.minInvestRp,
        maxInvestRp: maxInvestRp ?? this.maxInvestRp,
        workingCapitalMonths: workingCapitalMonths ?? this.workingCapitalMonths,
      );

  Map<String, dynamic> toJson() => {
        'goalId': goalId,
        'capitalRange': capitalRange,
        'savedAtText': savedAtText,
        'minInvestRp': minInvestRp,
        'maxInvestRp': maxInvestRp,
        'workingCapitalMonths': workingCapitalMonths,
      };

  factory GrowthPlanData.fromJson(Map<String, dynamic> json) => GrowthPlanData(
        goalId: (json['goalId'] as String?) ??
            BussnDummyData4B.growthGoals.first.id,
        capitalRange: (json['capitalRange'] as String?) ??
            BussnDummyData4B.growthCapitalRanges[1],
        savedAtText: json['savedAtText'] as String?,
        minInvestRp: (json['minInvestRp'] as int?) ?? 10000000,
        maxInvestRp: (json['maxInvestRp'] as int?) ?? 20000000,
        workingCapitalMonths: (json['workingCapitalMonths'] as int?) ?? 1,
      );
}

/// Hasil proyeksi modal berentang dari server / Rule Engine (PRD F-05).
/// Layar HP tidak menghitung rumus sendiri — hanya menampilkan output ini.
class CapitalProjectionResult {
  const CapitalProjectionResult({
    required this.minTotalRp,
    required this.maxTotalRp,
    required this.rangeText,
    required this.workingCapitalText,
    required this.reserveBufferText,
    required this.paybackText,
    required this.paybackWarning,
    required this.disclaimerText,
  });

  final int minTotalRp;
  final int maxTotalRp;
  final String rangeText;
  final String workingCapitalText;
  final String reserveBufferText;
  final String paybackText;
  final String? paybackWarning;
  final String disclaimerText;
}

class ChatMessageData {
  const ChatMessageData({
    required this.isUser,
    required this.text,
    this.timeText = 'Baru saja',
    this.actionLabel,
    this.actionRoute,
  });

  final bool isUser;
  final String text;
  final String timeText;
  final String? actionLabel;
  final String? actionRoute;

  ChatMessageSample toSample() => ChatMessageSample(
        isUser: isUser,
        text: text,
        timeText: timeText,
        actionLabel: actionLabel,
        actionRoute: actionRoute,
      );

  Map<String, dynamic> toJson() => {
        'isUser': isUser,
        'text': text,
        'timeText': timeText,
        'actionLabel': actionLabel,
        'actionRoute': actionRoute,
      };

  factory ChatMessageData.fromJson(Map<String, dynamic> json) =>
      ChatMessageData(
        isUser: (json['isUser'] as bool?) ?? false,
        text: (json['text'] as String?) ?? '',
        timeText: (json['timeText'] as String?) ?? 'Baru saja',
        actionLabel: json['actionLabel'] as String?,
        actionRoute: json['actionRoute'] as String?,
      );
}

enum AnomalyFeedback { belumDitandai, wajar, salahCatat }

/// Peringatan deteksi lonjakan biaya (A01) atau kenaikan harga bahan (A02) — PRD E3-02.
class AnomalyAlertSample {
  const AnomalyAlertSample({
    required this.id,
    required this.ruleId,
    required this.title,
    required this.oldValueText,
    required this.newValueText,
    required this.merchantOrCategory,
    required this.severity,
    required this.detectedDateText,
  });

  final String id;
  final String ruleId; // 'A01' atau 'A02'
  final String title;
  final String oldValueText;
  final String newValueText;
  final String merchantOrCategory;
  final ProblemSeverity severity;
  final String detectedDateText;
}

/// Penjelasan naratif AI + template cadangan deterministik — PRD F-01 & G7.
class NarrativeExplanationSample {
  const NarrativeExplanationSample({
    required this.aiText,
    required this.fallbackText,
  });

  final String aiText;
  final String fallbackText;
}

class DiagnosisScenarioSnapshot {
  const DiagnosisScenarioSnapshot({
    required this.scenario,
    required this.score,
    required this.scoreSummary,
    required this.streakLabel,
    required this.streakNote,
    required this.confidence,
    required this.indicators,
    required this.bepRevenueText,
    required this.bepUnitsText,
    required this.bepNote,
    required this.problems,
    required this.growthUnlocked,
    required this.growthUnlockReason,
    this.dataDays = 28,
    this.isProvisional = false,
    this.scoredIndicatorCount = 6,
    this.monthlyScoreTrend = const [],
    this.bepDailyAverageText = 'Rp683.000 / hari',
    this.bepSafetyRatioText = '3,9x (Aman)',
    this.bepBelowSafe = false,
    this.anomalies = const [],
    this.narrative = const NarrativeExplanationSample(
      aiText:
          'Skor kesiapan usahamu berada di 72/100 (Cukup Siap) dari 28 hari data. Arus kas sudah positif (+Rp3,95 jt), namun memisahkan transaksi pribadi dan mengecek kenaikan harga bahan akan mengangkat skormu lebih cepat.',
      fallbackText:
          'Skor kesiapan usaha saat ini 72/100 (Cukup Siap) dengan keyakinan Sedang dari 28 hari data. Fokus perbaikan utama: pisahkan transaksi pribadi dan pantau margin produk.',
    ),
  });

  final DemoScenario scenario;
  final int score;
  final String scoreSummary;
  final String streakLabel;
  final String streakNote;
  final ConfidenceSample confidence;
  final List<IndicatorDetailSample> indicators;
  final String bepRevenueText;
  final String bepUnitsText;
  final String bepNote;
  final List<ProblemSample> problems;
  final bool growthUnlocked;
  final String growthUnlockReason;
  final int dataDays;
  final bool isProvisional;
  final int scoredIndicatorCount;
  final List<TrendBarSample> monthlyScoreTrend;
  final String bepDailyAverageText;
  final String bepSafetyRatioText;
  final bool bepBelowSafe;
  final List<AnomalyAlertSample> anomalies;
  final NarrativeExplanationSample narrative;
}

class PdfExportOutcome {
  const PdfExportOutcome({
    required this.fileName,
    required this.periodLabel,
    required this.generatedAtText,
    required this.pdfBytes,
    required this.sizeBytes,
    required this.durationMs,
    required this.hppMethodLabel,
    required this.dataDays,
    this.insufficientDataLabel,
  });

  final String fileName;
  final String periodLabel;
  final String generatedAtText;
  final Uint8List pdfBytes;
  final int sizeBytes;
  final int durationMs;
  final String hppMethodLabel;
  final int dataDays;
  final String? insufficientDataLabel;

  bool get isDataInsufficient => dataDays < 30;
}
