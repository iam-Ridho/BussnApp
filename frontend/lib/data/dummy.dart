import 'package:material_ui/material_ui.dart';

/// Seluruh angka dan konten tiruan untuk Task 1 (tanpa perhitungan bisnis / backend).
abstract final class BussnDummy {
  static const String disclaimerText =
      'Skor ini pemandu kesiapan usaha, bukan penilaian kelayakan kredit.';

  // 4 contoh skor tetap untuk menguji seluruh rentang warna & label ScoreGauge
  static const List<ScoreSample> scoreSamples = [
    ScoreSample(
      score: 34,
      summary: 'Beberapa dasar pencatatan perlu kamu rapikan dulu.',
    ),
    ScoreSample(
      score: 52,
      summary: 'Catatan mulai rutin, namun uang pribadi masih tercampur.',
    ),
    ScoreSample(
      score: 72,
      summary:
          'Masih ada beberapa hal yang bisa kamu tingkatkan agar usahamu lebih siap berkembang.',
    ),
    ScoreSample(
      score: 86,
      summary: 'Pencatatanmu stabil dan arus kas usahamu terjaga rapi.',
    ),
  ];

  // Contoh 3 level keyakinan (ConfidenceBadge)
  static const List<ConfidenceSample> confidenceSamples = [
    ConfidenceSample(
      level: ConfidenceLevel.rendah,
      shortReason: 'baru 12 hari data',
      suggestion: 'Catat 2 hari lagi agar keyakinan naik ke Sedang.',
      factors: [
        ConfidenceFactor('Hari data tercatat', '12 / 30 hari'),
        ConfidenceFactor('Konsistensi catat', '4 hari berurutan'),
        ConfidenceFactor('Kualitas sumber', 'Sebagian rekap harian'),
        ConfidenceFactor('Kelengkapan indikator', '4 dari 7 indikator'),
      ],
    ),
    ConfidenceSample(
      level: ConfidenceLevel.sedang,
      shortReason: '28 hari data, banyak rekap harian',
      suggestion: 'Foto struk belanja bahan agar sumber data makin akurat.',
      factors: [
        ConfidenceFactor('Hari data tercatat', '28 / 30 hari'),
        ConfidenceFactor('Konsistensi catat', '11 hari berurutan'),
        ConfidenceFactor('Kualitas sumber', 'Campuran struk & rekap'),
        ConfidenceFactor('Kelengkapan indikator', '6 dari 7 indikator'),
      ],
    ),
    ConfidenceSample(
      level: ConfidenceLevel.tinggi,
      shortReason: '74 hari data',
      suggestion: 'Skor sudah stabil. Pertahankan kebiasaan mencatatmu.',
      factors: [
        ConfidenceFactor('Hari data tercatat', '74 hari'),
        ConfidenceFactor('Konsistensi catat', '26 hari berurutan'),
        ConfidenceFactor('Kualitas sumber', 'Mayoritas struk & mutasi'),
        ConfidenceFactor('Kelengkapan indikator', '7 dari 7 indikator'),
      ],
    ),
  ];

  // Contoh 7 indikator (termasuk 1 yang datanya belum cukup -> abu-abu)
  static const List<IndicatorSample> indicatorSamples = [
    IndicatorSample(
      name: 'Kesehatan Keuangan',
      score: 80,
      icon: Icons.account_balance_wallet_rounded,
    ),
    IndicatorSample(
      name: 'Administrasi Usaha',
      score: 82,
      icon: Icons.assignment_turned_in_rounded,
    ),
    IndicatorSample(
      name: 'Pemisahan Keuangan',
      score: 45,
      icon: Icons.call_split_rounded,
    ),
    IndicatorSample(
      name: 'Kesiapan Berkembang',
      score: 68,
      icon: Icons.trending_up_rounded,
    ),
    IndicatorSample(
      name: 'Arus Kas Mingguan',
      score: 36,
      icon: Icons.water_drop_rounded,
    ),
    IndicatorSample(
      name: 'Stabilitas Stok Bahan',
      score: null,
      requirementNote: 'Butuh 14 hari catatan bahan baku',
      icon: Icons.inventory_2_rounded,
    ),
  ];

  // Contoh kartu masalah (ProblemCard)
  static const List<ProblemSample> problemSamples = [
    ProblemSample(
      title: 'Uang pribadi dan usaha masih tercampur',
      triggerText: '42% transaksi belum dipisah',
      severity: ProblemSeverity.tinggi,
      description:
          'Rekening pribadi dan usaha masih dipakai bersama sehingga arus kas asli sulit dibaca.',
    ),
    ProblemSample(
      title: 'Margin minuman andalan mulai menyempit',
      triggerText: 'Harga bahan naik 14% bulan ini',
      severity: ProblemSeverity.sedang,
      description:
          'Harga beli susu dan gula meningkat sementara harga jual belum disesuaikan.',
    ),
  ];

  // Contoh kartu langkah (ActionCard)
  static const List<ActionSample> actionSamples = [
    ActionSample(
      id: 'act_1',
      title: 'Buka rekening khusus usaha',
      targetDate: 'Target: 2 Minggu',
      status: ActionStatus.sedangJalan,
      isPriority: true,
      verifiedByData: false,
      icon: Icons.account_balance_rounded,
    ),
    ActionSample(
      id: 'act_2',
      title: 'Catat transaksi rutin setiap hari',
      targetDate: 'Target: 14 Hari',
      status: ActionStatus.belumMulai,
      isPriority: true,
      verifiedByData: false,
      icon: Icons.edit_note_rounded,
    ),
    ActionSample(
      id: 'act_3',
      title: 'Foto struk belanja bahan baku utama',
      targetDate: 'Target: 1 Minggu',
      status: ActionStatus.selesai,
      isPriority: false,
      verifiedByData: true,
      icon: Icons.receipt_long_rounded,
    ),
  ];

  // Contoh struk tiruan untuk ReceiptCard (angka statis, tanpa penjumlahan)
  static const ReceiptSample receiptSample = ReceiptSample(
    storeName: 'Toko Bahan Jaya Samarinda',
    dateTimeText: '23 Des 2026 • 09:15 WITA',
    receiptCode: 'STR-20261223-014',
    categoryTag: 'Usaha',
    items: [
      ReceiptLine('Gula Pasir 5 kg', '1x', 'Rp85.000'),
      ReceiptLine('Susu UHT Full Cream 1 L', '12x', 'Rp216.000'),
      ReceiptLine('Cup 16oz + Tutup (200 pcs)', '1x', 'Rp94.000'),
    ],
    totalText: 'Rp395.000',
    paymentMethod: 'QRIS Usaha',
  );

  // Contoh pertanyaan cepat AI Consultant (untuk Chip)
  static const List<String> promptChips = [
    'Kenapa skor usahaku belum naik?',
    'Bagaimana cara menjaga margin tetap rapi?',
    'Apa yang perlu kamu siapkan sebelum tambah cabang?',
  ];

  // Data statis grafik tren mingguan (untuk demo animasi grafik 500 ms)
  static const List<TrendBarSample> weeklyTrend = [
    TrendBarSample('Sen', 4.2),
    TrendBarSample('Sel', 5.1),
    TrendBarSample('Rab', 4.7),
    TrendBarSample('Kam', 6.3),
    TrendBarSample('Jum', 7.4),
    TrendBarSample('Sab', 8.2),
    TrendBarSample('Min', 6.8),
  ];

  // Menu Sheet Catat (tampilan saja)
  static const List<CatatOption> catatOptions = [
    CatatOption(
      title: 'Foto Struk Belanja',
      subtitle: 'Pindai otomatis pengeluaran bahan baku',
      icon: Icons.document_scanner_rounded,
      isPrimary: true,
    ),
    CatatOption(
      title: 'Penjualan Cepat',
      subtitle: 'Catat pemasukan harian dalam satu ketukan',
      icon: Icons.point_of_sale_rounded,
    ),
    CatatOption(
      title: 'Pengeluaran Manual',
      subtitle: 'Tulis biaya operasional tanpa struk',
      icon: Icons.payments_rounded,
    ),
    CatatOption(
      title: 'Rekap Harian',
      subtitle: 'Ringkas omzet harian saat toko lagi ramai',
      icon: Icons.fact_check_rounded,
    ),
    CatatOption(
      title: 'Impor Mutasi CSV',
      subtitle: 'Masukkan riwayat rekening usaha sekaligus',
      icon: Icons.upload_file_rounded,
    ),
  ];

  // --- Data Tiruan Task 2 (Onboarding, Masuk/Daftar, Setup, Beranda) ---

  static const List<OnboardingSlideData> onboardingSlides = [
    OnboardingSlideData(
      badge: 'Langkah 1 • Catat Cepat',
      title: 'Catat keuangan usahamu tanpa ribet',
      description:
          'Cukup foto struk belanja bahan atau ketuk penjualan harian. Semua catatan tersusun rapi otomatis.',
    ),
    OnboardingSlideData(
      badge: 'Langkah 2 • Pahami Kondisi',
      title: 'Lihat skor kesiapan usaha secara transparan',
      description:
          'Kenali kesehatan arus kas, pemisahan uang pribadi, dan masalah utama usahamu lewat angka yang mudah dibaca.',
    ),
    OnboardingSlideData(
      badge: 'Langkah 3 • Tumbuh Terarah',
      title: 'Ikuti langkah perbaikan yang jelas setiap pekan',
      description:
          'Dapatkan panduan bertahap sesuai kondisi usahamu agar keuangan makin sehat dan siap berkembang.',
    ),
  ];

  // Contoh kredensial default untuk pratinjau Login/Daftar (tanpa autentikasi nyata)
  static const String sampleUserName = 'Said';
  static const String sampleBusinessName = 'Kedai Minuman Said';
  static const String sampleEmail = 'said.usaha@gmail.com';

  // Opsi Profil Usaha & Setup Awal (5 langkah)
  static const List<String> businessCategories = [
    'Makanan & Minuman',
    'Retail',
    'Jasa',
    'Usaha Rumahan',
    'Lainnya',
  ];

  static const List<String> businessDurations = [
    '< 1 Tahun',
    '1 - 2 Tahun',
    '3 - 5 Tahun',
    '> 5 Tahun',
  ];

  static const List<String> employeeCounts = [
    'Sendiri',
    '2 - 5 orang',
    '6 - 10 orang',
    '> 10 orang',
  ];

  static const List<String> nibStatuses = [
    'Sudah punya',
    'Sedang proses',
    'Belum punya',
  ];

  static const List<String> separationOptions = [
    'Ya, rekening sudah terpisah',
    'Belum, masih campur pribadi',
  ];

  static const String defaultInitialCash = '4.500.000';
  static const String defaultInitialCapital = '15.000.000';
  static const String defaultInitialAsset = '8.200.000';
  static const String defaultInitialDebt = '2.000.000';
  static const String defaultInitialInstallment = '450.000';
  static const String defaultInitialStock = '3.100.000';

  // Data Beranda (statis, tanpa perhitungan)
  static const int homeScore = 72;
  static const String homeScoreSummary =
      'Masih ada beberapa hal yang bisa kamu tingkatkan agar usahamu lebih siap berkembang.';
  static const int homeDayOneScore = 45;
  static const String homeDayOneSummary =
      'Skor sementara dari profil usahamu. Mulai catat transaksi agar gambaran usahamu makin akurat.';

  static const String homeTodayRevenue = 'Rp1.250.000';
  static const String homeTodayRevenueNote = '+12% dibanding kemarin';
  static const String homeStreakDays = '11 hari';
  static const String homeStreakNote = 'Catatan berurutan';

  static const ConfidenceSample homeDayOneConfidence = ConfidenceSample(
    level: ConfidenceLevel.rendah,
    shortReason: 'belum ada data transaksi',
    suggestion: 'Catat penjualan atau foto struk pertamamu hari ini.',
    factors: [
      ConfidenceFactor('Hari data tercatat', '0 / 30 hari'),
      ConfidenceFactor('Konsistensi catat', 'Baru mulai hari ini'),
      ConfidenceFactor('Kualitas sumber', 'Baru dari profil usaha'),
      ConfidenceFactor('Kelengkapan indikator', '2 dari 7 indikator'),
    ],
  );

  // 3 Masalah Teratas untuk Beranda (TASK_2.md langkah 4)
  static const List<ProblemSample> homeTopProblems = [
    ProblemSample(
      title: 'Uang pribadi dan usaha masih tercampur',
      triggerText: '42% transaksi belum dipisah',
      severity: ProblemSeverity.tinggi,
      description:
          'Rekening pribadi dan usaha masih dipakai bersama sehingga arus kas asli sulit kamu baca.',
    ),
    ProblemSample(
      title: 'Margin minuman andalan mulai menyempit',
      triggerText: 'Harga bahan naik 14% bulan ini',
      severity: ProblemSeverity.sedang,
      description:
          'Harga beli susu dan gula naik sementara harga jual menu utama belum disesuaikan.',
    ),
    ProblemSample(
      title: 'Struk belanja harian belum rutin difoto',
      triggerText: '5 hari terakhir baru rekap manual',
      severity: ProblemSeverity.rendah,
      description:
          'Foto struk belanja bahan membantu catatan pengeluaran dan stok tetap akurat.',
    ),
  ];

  // 4 Aspek Beranda (sesuai 201637.png)
  static const List<HomeAspectItem> homeAspects = [
    HomeAspectItem(
      title: 'Kesehatan Keuangan',
      statusText: '80% • Baik',
      icon: Icons.smart_toy_outlined,
    ),
    HomeAspectItem(
      title: 'Administrasi',
      statusText: '60% • Cukup',
      icon: Icons.assignment_outlined,
    ),
    HomeAspectItem(
      title: 'Pemisahan Keuangan',
      statusText: '50% • Cukup',
      icon: Icons.trending_up_rounded,
    ),
    HomeAspectItem(
      title: 'Pertumbuhan',
      statusText: '70% • Baik',
      icon: Icons.calendar_today_rounded,
    ),
  ];

  // Daftar periksa 3 langkah hari pertama (PRD 6.5)
  static const List<DayOneChecklistItem> dayOneChecklist = [
    DayOneChecklistItem(
      title: 'Catat penjualan pertama',
      subtitle: 'Masukkan omzet pertamamu lewat menu Catat',
      icon: Icons.point_of_sale_rounded,
    ),
    DayOneChecklistItem(
      title: 'Foto struk belanja pertama',
      subtitle: 'Simpan bukti pembelian bahan baku usahamu',
      icon: Icons.document_scanner_rounded,
    ),
    DayOneChecklistItem(
      title: 'Aktifkan pengingat harian',
      subtitle: 'Biar kamu tidak lupa mencatat di akhir hari',
      icon: Icons.notifications_active_outlined,
    ),
  ];

  // --- Data Tiruan Task 3A (Alur Catat: Scan, Konfirmasi, Penjualan, Pengeluaran, Rekap) ---

  // 10 kategori pengeluaran resmi PRD 3.0
  static const List<ExpenseCategorySample> expenseCategories = [
    ExpenseCategorySample(
      code: 'bahan_baku',
      name: 'Bahan baku',
      group: 'HPP',
      icon: Icons.kitchen_rounded,
    ),
    ExpenseCategorySample(
      code: 'kemasan',
      name: 'Kemasan',
      group: 'HPP',
      icon: Icons.takeout_dining_rounded,
    ),
    ExpenseCategorySample(
      code: 'tenaga_kerja',
      name: 'Gaji dan upah',
      group: 'Operasional',
      icon: Icons.groups_rounded,
    ),
    ExpenseCategorySample(
      code: 'sewa',
      name: 'Sewa tempat',
      group: 'Operasional',
      icon: Icons.store_mall_directory_rounded,
    ),
    ExpenseCategorySample(
      code: 'utilitas',
      name: 'Listrik, air, internet',
      group: 'Operasional',
      icon: Icons.bolt_rounded,
    ),
    ExpenseCategorySample(
      code: 'transport',
      name: 'Transportasi & kirim',
      group: 'Operasional',
      icon: Icons.local_shipping_rounded,
    ),
    ExpenseCategorySample(
      code: 'pemasaran',
      name: 'Promosi & pemasaran',
      group: 'Operasional',
      icon: Icons.campaign_rounded,
    ),
    ExpenseCategorySample(
      code: 'perawatan_alat',
      name: 'Perawatan peralatan',
      group: 'Operasional',
      icon: Icons.build_rounded,
    ),
    ExpenseCategorySample(
      code: 'administrasi_pajak',
      name: 'Administrasi & pajak',
      group: 'Operasional',
      icon: Icons.description_rounded,
    ),
    ExpenseCategorySample(
      code: 'lainnya',
      name: 'Lainnya',
      group: 'Operasional',
      icon: Icons.more_horiz_rounded,
    ),
  ];

  // Nominal cepat tiruan untuk Penjualan Cepat (tanpa perhitungan)
  static const List<QuickSalePreset> quickSalePresets = [
    QuickSalePreset(label: 'Es Teh Jumbo', digits: '10000', displayText: 'Rp10.000'),
    QuickSalePreset(label: 'Kopi Susu Gula Aren', digits: '18000', displayText: 'Rp18.000'),
    QuickSalePreset(label: 'Paket Hemat 2 Cup', digits: '32000', displayText: 'Rp32.000'),
    QuickSalePreset(label: 'Pesanan Rombongan', digits: '125000', displayText: 'Rp125.000'),
  ];

  static const List<String> paymentMethods = ['Tunai', 'QRIS', 'Transfer'];

  static const List<String> quickDateChoices = [
    'Hari ini • 24 Des 2026',
    'Kemarin • 23 Des 2026',
    '22 Des 2026',
  ];

  // Contoh struk pembanding untuk dialog struk dobel (PRD B1-03)
  static const DuplicateReceiptSample duplicateReceiptExisting =
      DuplicateReceiptSample(
    storeName: 'Toko Bahan Jaya Samarinda',
    dateText: '23 Des 2026 • 09:15 WITA',
    totalText: 'Rp395.000',
    receiptCode: 'STR-20261223-014',
    reason:
        'Nama toko, tanggal, dan total belanja sama persis dengan struk yang sudah kamu simpan.',
  );

  // Contoh ringkasan penjualan harian statis untuk layar Rekap Harian
  static const String recapExistingSalesText = 'Rp420.000';
  static const String recapDefaultInput = '1.250.000';
  static const String recapDifferencePreviewText = 'Rp830.000';

  static const ReceiptSample quickSaleSavedSample = ReceiptSample(
    storeName: 'Penjualan Cepat • Kedai Minuman Said',
    dateTimeText: '24 Des 2026 • 14:50 WITA',
    receiptCode: 'PJL-20261224-021',
    categoryTag: 'Usaha',
    items: [
      ReceiptLine('Transaksi Penjualan Cepat', '1x', 'Rp25.000'),
    ],
    totalText: 'Rp25.000',
    paymentMethod: 'QRIS Usaha',
  );

  static const ReceiptSample manualExpenseSavedSample = ReceiptSample(
    storeName: 'Pengeluaran Manual • Bahan baku',
    dateTimeText: '24 Des 2026 • 14:52 WITA',
    receiptCode: 'KLR-20261224-008',
    categoryTag: 'Usaha',
    items: [
      ReceiptLine('Belanja pasar tradisional (tanpa struk)', '1x', 'Rp145.000'),
    ],
    totalText: 'Rp145.000',
    paymentMethod: 'Tunai Usaha',
  );

  static const ReceiptSample dailyRecapSavedSample = ReceiptSample(
    storeName: 'Rekap Harian • Kedai Minuman Said',
    dateTimeText: '24 Des 2026 • 17:05 WITA',
    receiptCode: 'RKP-20261224-001',
    categoryTag: 'Usaha',
    items: [
      ReceiptLine('Total omzet harian tercatat', '1x', 'Rp1.250.000'),
      ReceiptLine('Selisih tambahan (anti ganda)', '1x', 'Rp830.000'),
    ],
    totalText: 'Rp1.250.000',
    paymentMethod: 'Campuran (Tunai & QRIS)',
  );
}

class ExpenseCategorySample {
  const ExpenseCategorySample({
    required this.code,
    required this.name,
    required this.group,
    required this.icon,
  });

  final String code;
  final String name;
  final String group;
  final IconData icon;
}

class QuickSalePreset {
  const QuickSalePreset({
    required this.label,
    required this.digits,
    required this.displayText,
  });

  final String label;
  final String digits;
  final String displayText;
}

class DuplicateReceiptSample {
  const DuplicateReceiptSample({
    required this.storeName,
    required this.dateText,
    required this.totalText,
    required this.receiptCode,
    required this.reason,
  });

  final String storeName;
  final String dateText;
  final String totalText;
  final String receiptCode;
  final String reason;
}

// --- Data Tiruan Task 3B (Daftar Transaksi, Impor CSV, Tag Massal, Katalog, Resep, Stok) ---

abstract final class BussnDummyData3B {
  static const List<TransactionListSample> transactions = [
    TransactionListSample(
      id: 'tx_1',
      title: 'Toko Bahan Jaya Samarinda',
      subtitle: 'Bahan baku • Foto Struk',
      dateText: '24 Des 2026 • 09:15',
      amountText: '-Rp395.000',
      isIncome: false,
      tag: 'usaha',
      sourceLabel: 'Struk',
    ),
    TransactionListSample(
      id: 'tx_2',
      title: 'Penjualan Cepat QRIS',
      subtitle: 'Penjualan harian • QRIS',
      dateText: '24 Des 2026 • 11:40',
      amountText: '+Rp240.000',
      isIncome: true,
      tag: 'usaha',
      sourceLabel: 'Cepat',
    ),
    TransactionListSample(
      id: 'tx_3',
      title: 'Transfer Masuk Pelanggan',
      subtitle: 'Mutasi CSV • Perlu ditag',
      dateText: '24 Des 2026 • 12:10',
      amountText: '+Rp320.000',
      isIncome: true,
      tag: 'belum_ditag',
      sourceLabel: 'CSV',
    ),
    TransactionListSample(
      id: 'tx_4',
      title: 'Belanja Toko Bahan Jaya',
      subtitle: 'Mutasi CSV • Perlu ditag',
      dateText: '23 Des 2026 • 16:05',
      amountText: '-Rp140.000',
      isIncome: false,
      tag: 'belum_ditag',
      sourceLabel: 'CSV',
    ),
    TransactionListSample(
      id: 'tx_5',
      title: 'Belanja Pribadi Minimarket',
      subtitle: 'Mutasi CSV • Perlu ditag',
      dateText: '23 Des 2026 • 19:20',
      amountText: '-Rp68.000',
      isIncome: false,
      tag: 'belum_ditag',
      sourceLabel: 'CSV',
    ),
    TransactionListSample(
      id: 'tx_6',
      title: 'Rekap Penjualan Sore',
      subtitle: 'Rekap harian • Campuran',
      dateText: '23 Des 2026 • 17:30',
      amountText: '+Rp830.000',
      isIncome: true,
      tag: 'usaha',
      sourceLabel: 'Rekap',
    ),
    TransactionListSample(
      id: 'tx_7',
      title: 'Makan Siang Pribadi',
      subtitle: 'Pengeluaran pribadi',
      dateText: '22 Des 2026 • 13:05',
      amountText: '-Rp35.000',
      isIncome: false,
      tag: 'pribadi',
      sourceLabel: 'Manual',
    ),
  ];

  static const String csvFileName = 'mutasi_rekening_des2026.csv';
  static const String csvFileMeta = 'UTF-8 • 42 KB • 5 baris terdeteksi';

  static const List<CsvRowSample> csvRows = [
    CsvRowSample(
      dateText: '24 Des 2026',
      description: 'QRIS PENJUALAN SORE',
      amountText: '+Rp185.000',
      isCredit: true,
      status: CsvRowStatus.cocok,
    ),
    CsvRowSample(
      dateText: '24 Des 2026',
      description: 'TRF MASUK PELANGGAN KEDAI',
      amountText: '+Rp320.000',
      isCredit: true,
      status: CsvRowStatus.belumTercatat,
    ),
    CsvRowSample(
      dateText: '23 Des 2026',
      description: 'QRIS TOKO BAHAN JAYA',
      amountText: '-Rp395.000',
      isCredit: false,
      status: CsvRowStatus.duplikat,
    ),
    CsvRowSample(
      dateText: '23 Des 2026',
      description: 'DEBIT TOKO BAHAN JAYA',
      amountText: '-Rp140.000',
      isCredit: false,
      status: CsvRowStatus.belumTercatat,
    ),
    CsvRowSample(
      dateText: '23 Des 2026',
      description: 'MINIMARKET SAMARINDA',
      amountText: '-Rp68.000',
      isCredit: false,
      status: CsvRowStatus.belumTercatat,
    ),
  ];

  static const List<ProductCatalogSample> catalogProducts = [
    ProductCatalogSample(
      id: 'prd_1',
      name: 'Es Kopi Susu Gula Aren',
      category: 'Minuman Kopi',
      sellPriceText: 'Rp18.000',
      hppText: 'Rp9.200',
      marginRpText: 'Rp8.800',
      marginPercentText: '49%',
      isLowMargin: false,
      hasRecipe: true,
      ingredients: [
        RecipeIngredientSample('Espresso House Blend', '30', 'ml'),
        RecipeIngredientSample('Susu UHT Full Cream', '120', 'ml'),
        RecipeIngredientSample('Sirup Gula Aren', '25', 'ml'),
        RecipeIngredientSample('Cup 16oz + Tutup', '1', 'pcs'),
      ],
    ),
    ProductCatalogSample(
      id: 'prd_2',
      name: 'Es Teh Melati Jumbo',
      category: 'Minuman Teh',
      sellPriceText: 'Rp10.000',
      hppText: 'Rp4.100',
      marginRpText: 'Rp5.900',
      marginPercentText: '59%',
      isLowMargin: false,
      hasRecipe: true,
      ingredients: [
        RecipeIngredientSample('Teh Melati Premium', '8', 'gr'),
        RecipeIngredientSample('Gula Pasir', '25', 'gr'),
        RecipeIngredientSample('Es Batu Kristal', '150', 'gr'),
        RecipeIngredientSample('Cup 22oz + Tutup', '1', 'pcs'),
      ],
    ),
    ProductCatalogSample(
      id: 'prd_3',
      name: 'Matcha Latte Creamy',
      category: 'Minuman Non-Kopi',
      sellPriceText: 'Rp20.000',
      hppText: 'Rp16.600',
      marginRpText: 'Rp3.400',
      marginPercentText: '17%',
      isLowMargin: true,
      hasRecipe: true,
      ingredients: [
        RecipeIngredientSample('Bubuk Matcha Ceremonial', '12', 'gr'),
        RecipeIngredientSample('Susu UHT Full Cream', '140', 'ml'),
        RecipeIngredientSample('Cup 16oz + Tutup', '1', 'pcs'),
      ],
    ),
    ProductCatalogSample(
      id: 'prd_4',
      name: 'Roti Bakar Cokelat Keju',
      category: 'Camilan',
      sellPriceText: 'Rp15.000',
      hppText: 'Rp12.400',
      marginRpText: 'Rp2.600',
      marginPercentText: '17%',
      isLowMargin: true,
      hasRecipe: true,
      ingredients: [
        RecipeIngredientSample('Roti Tawar Tebal', '2', 'lembar'),
        RecipeIngredientSample('Meses Cokelat', '20', 'gr'),
        RecipeIngredientSample('Keju Cheddar Parut', '25', 'gr'),
      ],
    ),
    ProductCatalogSample(
      id: 'prd_5',
      name: 'Es Cokelat Klasik (Baru)',
      category: 'Minuman Non-Kopi',
      sellPriceText: 'Rp16.000',
      hppText: 'Belum ada resep',
      marginRpText: '-',
      marginPercentText: '-',
      isLowMargin: false,
      hasRecipe: false,
      ingredients: [],
    ),
  ];

  static const List<RecipeIngredientSample> presetRecipeAdditions = [
    RecipeIngredientSample('Gula Pasir', '20', 'gr'),
    RecipeIngredientSample('Susu UHT Full Cream', '120', 'ml'),
    RecipeIngredientSample('Sirup Gula Aren', '25', 'ml'),
    RecipeIngredientSample('Cup 16oz + Tutup', '1', 'pcs'),
    RecipeIngredientSample('Es Batu Kristal', '120', 'gr'),
  ];

  static const List<StockItemSample> stockItems = [
    StockItemSample(
      name: 'Susu UHT Full Cream 1 L',
      qtyText: '4 kotak',
      minText: 'Batas tipis: 6 kotak',
      lastPriceText: 'Rp18.000 / kotak',
      status: StockLevelStatus.tipis,
    ),
    StockItemSample(
      name: 'Cup 16oz + Tutup',
      qtyText: '45 pcs',
      minText: 'Batas tipis: 80 pcs',
      lastPriceText: 'Rp470 / pcs',
      status: StockLevelStatus.tipis,
    ),
    StockItemSample(
      name: 'Es Batu Kristal',
      qtyText: '-2 kg',
      minText: 'Stok minus • periksa catatan',
      lastPriceText: 'Rp4.000 / kg',
      status: StockLevelStatus.minus,
    ),
    StockItemSample(
      name: 'Gula Pasir',
      qtyText: '12 kg',
      minText: 'Batas tipis: 5 kg',
      lastPriceText: 'Rp17.000 / kg',
      status: StockLevelStatus.aman,
    ),
    StockItemSample(
      name: 'Teh Melati Premium',
      qtyText: '2,4 kg',
      minText: 'Batas tipis: 1 kg',
      lastPriceText: 'Rp65.000 / kg',
      status: StockLevelStatus.aman,
    ),
    StockItemSample(
      name: 'Sirup Gula Aren',
      qtyText: '6 botol',
      minText: 'Batas tipis: 3 botol',
      lastPriceText: 'Rp32.000 / botol',
      status: StockLevelStatus.aman,
    ),
  ];
}

enum CsvRowStatus { cocok, belumTercatat, duplikat }

enum StockLevelStatus { aman, tipis, minus }

class TransactionListSample {
  const TransactionListSample({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.dateText,
    required this.amountText,
    required this.isIncome,
    required this.tag,
    required this.sourceLabel,
  });

  final String id;
  final String title;
  final String subtitle;
  final String dateText;
  final String amountText;
  final bool isIncome;
  final String tag; // 'usaha', 'pribadi', 'belum_ditag'
  final String sourceLabel;

  TransactionListSample copyWith({String? tag}) {
    return TransactionListSample(
      id: id,
      title: title,
      subtitle: subtitle,
      dateText: dateText,
      amountText: amountText,
      isIncome: isIncome,
      tag: tag ?? this.tag,
      sourceLabel: sourceLabel,
    );
  }
}

class CsvRowSample {
  const CsvRowSample({
    required this.dateText,
    required this.description,
    required this.amountText,
    required this.isCredit,
    required this.status,
  });

  final String dateText;
  final String description;
  final String amountText;
  final bool isCredit;
  final CsvRowStatus status;
}

class RecipeIngredientSample {
  const RecipeIngredientSample(this.name, this.qty, this.unit);
  final String name;
  final String qty;
  final String unit;
}

class ProductCatalogSample {
  const ProductCatalogSample({
    required this.id,
    required this.name,
    required this.category,
    required this.sellPriceText,
    required this.hppText,
    required this.marginRpText,
    required this.marginPercentText,
    required this.isLowMargin,
    required this.hasRecipe,
    required this.ingredients,
  });

  final String id;
  final String name;
  final String category;
  final String sellPriceText;
  final String hppText;
  final String marginRpText;
  final String marginPercentText;
  final bool isLowMargin;
  final bool hasRecipe;
  final List<RecipeIngredientSample> ingredients;
}

class StockItemSample {
  const StockItemSample({
    required this.name,
    required this.qtyText,
    required this.minText,
    required this.lastPriceText,
    required this.status,
  });

  final String name;
  final String qtyText;
  final String minText;
  final String lastPriceText;
  final StockLevelStatus status;
}

class OnboardingSlideData {
  const OnboardingSlideData({
    required this.badge,
    required this.title,
    required this.description,
  });

  final String badge;
  final String title;
  final String description;
}

class HomeAspectItem {
  const HomeAspectItem({
    required this.title,
    required this.statusText,
    required this.icon,
  });

  final String title;
  final String statusText;
  final IconData icon;
}

class DayOneChecklistItem {
  const DayOneChecklistItem({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;
}

enum ConfidenceLevel { rendah, sedang, tinggi }

enum ProblemSeverity { rendah, sedang, tinggi }

enum ActionStatus { belumMulai, sedangJalan, selesai }

class ScoreSample {
  const ScoreSample({required this.score, required this.summary});
  final int score;
  final String summary;
}

class ConfidenceFactor {
  const ConfidenceFactor(this.label, this.value);
  final String label;
  final String value;
}

class ConfidenceSample {
  const ConfidenceSample({
    required this.level,
    required this.shortReason,
    required this.suggestion,
    required this.factors,
  });

  final ConfidenceLevel level;
  final String shortReason;
  final String suggestion;
  final List<ConfidenceFactor> factors;
}

class IndicatorSample {
  const IndicatorSample({
    required this.name,
    required this.score,
    required this.icon,
    this.requirementNote,
  });

  final String name;
  final int? score;
  final IconData icon;
  final String? requirementNote;
}

class ProblemSample {
  const ProblemSample({
    required this.title,
    required this.triggerText,
    required this.severity,
    required this.description,
  });

  final String title;
  final String triggerText;
  final ProblemSeverity severity;
  final String description;
}

class ActionSample {
  const ActionSample({
    required this.id,
    required this.title,
    required this.targetDate,
    required this.status,
    required this.isPriority,
    required this.verifiedByData,
    required this.icon,
  });

  final String id;
  final String title;
  final String targetDate;
  final ActionStatus status;
  final bool isPriority;
  final bool verifiedByData;
  final IconData icon;
}

class ReceiptLine {
  const ReceiptLine(this.name, this.qty, this.priceText);
  final String name;
  final String qty;
  final String priceText;
}

class ReceiptSample {
  const ReceiptSample({
    required this.storeName,
    required this.dateTimeText,
    required this.receiptCode,
    required this.categoryTag,
    required this.items,
    required this.totalText,
    required this.paymentMethod,
  });

  final String storeName;
  final String dateTimeText;
  final String receiptCode;
  final String categoryTag;
  final List<ReceiptLine> items;
  final String totalText;
  final String paymentMethod;
}

class TrendBarSample {
  const TrendBarSample(this.day, this.value);
  final String day;
  final double value;
}

class CatatOption {
  const CatatOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isPrimary = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPrimary;
}
