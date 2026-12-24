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

  // 3 Masalah Teratas untuk Beranda (TASK_2.md langkah 4 & PRD E3-03 prioritas)
  static const List<ProblemSample> homeTopProblems = [
    ProblemSample(
      ruleCode: 'R03',
      title: 'Uang pribadi dan usaha masih tercampur',
      triggerText: '42% transaksi belum dipisah',
      severity: ProblemSeverity.tinggi,
      description:
          'Rekening pribadi dan usaha masih dipakai bersama sehingga arus kas asli sulit kamu baca.',
      impactScore: 5,
      easeScore: 4,
      priorityScore: 20,
    ),
    ProblemSample(
      ruleCode: 'R11',
      title: 'Margin minuman andalan mulai menyempit',
      triggerText: 'Harga bahan naik 14% bulan ini',
      severity: ProblemSeverity.sedang,
      description:
          'Harga beli susu dan gula naik sementara harga jual menu utama belum disesuaikan.',
      impactScore: 4,
      easeScore: 4,
      priorityScore: 16,
    ),
    ProblemSample(
      ruleCode: 'R08',
      title: 'Struk belanja harian belum rutin difoto',
      triggerText: '5 hari terakhir baru rekap manual',
      severity: ProblemSeverity.rendah,
      description:
          'Foto struk belanja bahan membantu catatan pengeluaran dan stok tetap akurat.',
      impactScore: 3,
      easeScore: 5,
      priorityScore: 15,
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
    this.ruleCode,
    this.impactScore,
    this.easeScore,
    this.priorityScore,
  });

  final String title;
  final String triggerText;
  final ProblemSeverity severity;
  final String description;
  final String? ruleCode;
  final int? impactScore;
  final int? easeScore;
  final int? priorityScore;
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

// ---------------------------------------------------------------------------
// Data Statis Task 4 Tahap A: Laporan (Laba Rugi, Arus Kas, Neraca, Tren, PDF)
// ---------------------------------------------------------------------------

class ReportLineSample {
  const ReportLineSample({
    required this.label,
    required this.amountText,
    this.isTotal = false,
    this.isPositive = false,
    this.isNegative = false,
  });

  final String label;
  final String amountText;
  final bool isTotal;
  final bool isPositive;
  final bool isNegative;
}

/// Memformat nilai daya tahan kas (runway) dari server (PRD D-02):
/// satu desimal dalam bulan, atau "tak terhingga" bila tidak ada pengeluaran.
String formatRunwayLabel(double? runwayMonths, {required bool hasExpense}) {
  if (!hasExpense || runwayMonths == null || !runwayMonths.isFinite) {
    return 'tak terhingga';
  }
  final formatted = runwayMonths.toStringAsFixed(1).replaceAll('.', ',');
  return '$formatted bulan';
}

/// Menentukan label pengelompokan grafik tren sesuai PRD D-04:
/// harian sampai 90 hari, mingguan sampai 6 bulan, bulanan untuk 1 tahun.
String reportGranularityForDays(int days) {
  if (days <= 90) return 'Harian';
  if (days <= 180) return 'Mingguan';
  return 'Bulanan';
}

class ReportPeriodSample {
  const ReportPeriodSample({
    required this.id,
    required this.label,
    required this.dateRange,
    required this.netProfitText,
    required this.netProfitDelta,
    required this.netCashText,
    required this.netCashDelta,
    required this.totalAssetsText,
    required this.balanceCheckText,
    required this.chartTitle,
    required this.chartUnit,
    required this.chartMaxY,
    required this.bars,
    required this.profitLossLines,
    required this.cashFlowLines,
    required this.balanceSheetLines,
    this.hppMethodLabel = 'dari katalog',
    this.grossMarginText = '52,1%',
    this.netMarginText = '29,4%',
    this.runwayText = '2,2 bulan',
    this.runwayNote =
        'Estimasi lama kas bertahan berdasarkan rata-rata pengeluaran usaha.',
    this.granularityLabel = 'Harian',
    this.expenseBars = const [],
    this.marginBars = const [],
  });

  final String id;
  final String label;
  final String dateRange;
  final String netProfitText;
  final String netProfitDelta;
  final String netCashText;
  final String netCashDelta;
  final String totalAssetsText;
  final String balanceCheckText;
  final String chartTitle;
  final String chartUnit;
  final double chartMaxY;
  final List<TrendBarSample> bars;
  final List<ReportLineSample> profitLossLines;
  final List<ReportLineSample> cashFlowLines;
  final List<ReportLineSample> balanceSheetLines;
  final String hppMethodLabel;
  final String grossMarginText;
  final String netMarginText;
  final String runwayText;
  final String runwayNote;
  final String granularityLabel;
  final List<TrendBarSample> expenseBars;
  final List<TrendBarSample> marginBars;
}

abstract final class BussnDummyData4A {
  static const List<ReportPeriodSample> periods = [
    ReportPeriodSample(
      id: 'des2026',
      label: 'Des 2026',
      dateRange: '1–24 Des 2026',
      netProfitText: 'Rp4.820.000',
      netProfitDelta: '+12% dibanding Nov 2026',
      netCashText: 'Rp3.950.000',
      netCashDelta: 'Saldo akhir kas Rp8.420.000',
      totalAssetsText: 'Rp21.650.000',
      balanceCheckText: 'Aset seimbang dengan Kewajiban + Modal',
      chartTitle: 'Tren Omzet Des 2026',
      chartUnit: 'x Rp500 rb',
      chartMaxY: 8,
      bars: [
        TrendBarSample('M1', 4.6),
        TrendBarSample('M2', 5.2),
        TrendBarSample('M3', 6.1),
        TrendBarSample('M4', 5.8),
        TrendBarSample('M5', 6.7),
        TrendBarSample('M6', 7.4),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp16.400.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp7.850.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp8.550.000', isTotal: true),
        ReportLineSample(label: 'Belanja Kemasan & Gas', amountText: '-Rp980.000'),
        ReportLineSample(label: 'Listrik, Air, & Internet', amountText: '-Rp650.000'),
        ReportLineSample(label: 'Sewa Tempat (porsi bulanan)', amountText: '-Rp1.200.000'),
        ReportLineSample(label: 'Gaji & Bantuan Harian', amountText: '-Rp900.000'),
        ReportLineSample(label: 'Laba Bersih Usaha', amountText: 'Rp4.820.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal Kas & Bank', amountText: 'Rp4.470.000'),
        ReportLineSample(label: 'Masuk: Penjualan Tunai', amountText: '+Rp9.120.000', isPositive: true),
        ReportLineSample(label: 'Masuk: Pembayaran QRIS', amountText: '+Rp7.280.000', isPositive: true),
        ReportLineSample(label: 'Keluar: Belanja Bahan Baku', amountText: '-Rp7.950.000', isNegative: true),
        ReportLineSample(label: 'Keluar: Beban Operasional', amountText: '-Rp3.730.000', isNegative: true),
        ReportLineSample(label: 'Keluar: Pengambilan Pribadi', amountText: '-Rp770.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir Kas & Bank', amountText: 'Rp8.420.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset: Kas & Rekening Usaha', amountText: 'Rp8.420.000'),
        ReportLineSample(label: 'Aset: Piutang Pelanggan', amountText: 'Rp650.000'),
        ReportLineSample(label: 'Aset: Persediaan Bahan Baku', amountText: 'Rp2.880.000'),
        ReportLineSample(label: 'Aset: Peralatan Kedai', amountText: 'Rp9.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp21.650.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Modal Awal Pemilik', amountText: 'Rp15.480.000'),
        ReportLineSample(label: 'Laba Ditahan Periode Ini', amountText: 'Rp4.820.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp21.650.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'dari katalog',
      grossMarginText: '52,1%',
      netMarginText: '29,4%',
      runwayText: '2,2 bulan',
      granularityLabel: 'Harian',
      expenseBars: [
        TrendBarSample('M1', 3.2),
        TrendBarSample('M2', 3.6),
        TrendBarSample('M3', 4.2),
        TrendBarSample('M4', 4.0),
        TrendBarSample('M5', 4.5),
        TrendBarSample('M6', 4.8),
      ],
      marginBars: [
        TrendBarSample('M1', 28.0),
        TrendBarSample('M2', 28.6),
        TrendBarSample('M3', 29.2),
        TrendBarSample('M4', 28.9),
        TrendBarSample('M5', 29.8),
        TrendBarSample('M6', 30.4),
      ],
    ),
    ReportPeriodSample(
      id: 'nov2026',
      label: 'Nov 2026',
      dateRange: '1–30 Nov 2026',
      netProfitText: 'Rp4.300.000',
      netProfitDelta: '+6% dibanding Okt 2026',
      netCashText: 'Rp3.120.000',
      netCashDelta: 'Saldo akhir kas Rp4.470.000',
      totalAssetsText: 'Rp19.120.000',
      balanceCheckText: 'Aset seimbang dengan Kewajiban + Modal',
      chartTitle: 'Tren Omzet Nov 2026',
      chartUnit: 'x Rp500 rb',
      chartMaxY: 8,
      bars: [
        TrendBarSample('M1', 4.1),
        TrendBarSample('M2', 4.4),
        TrendBarSample('M3', 4.9),
        TrendBarSample('M4', 5.0),
        TrendBarSample('M5', 5.3),
        TrendBarSample('M6', 5.7),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp14.850.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp7.050.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp7.800.000', isTotal: true),
        ReportLineSample(label: 'Belanja Kemasan & Gas', amountText: '-Rp890.000'),
        ReportLineSample(label: 'Listrik, Air, & Internet', amountText: '-Rp610.000'),
        ReportLineSample(label: 'Sewa Tempat (porsi bulanan)', amountText: '-Rp1.200.000'),
        ReportLineSample(label: 'Gaji & Bantuan Harian', amountText: '-Rp800.000'),
        ReportLineSample(label: 'Laba Bersih Usaha', amountText: 'Rp4.300.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal Kas & Bank', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Masuk: Penjualan Tunai', amountText: '+Rp8.250.000', isPositive: true),
        ReportLineSample(label: 'Masuk: Pembayaran QRIS', amountText: '+Rp6.600.000', isPositive: true),
        ReportLineSample(label: 'Keluar: Belanja Bahan Baku', amountText: '-Rp7.120.000', isNegative: true),
        ReportLineSample(label: 'Keluar: Beban Operasional', amountText: '-Rp3.500.000', isNegative: true),
        ReportLineSample(label: 'Keluar: Pengambilan Pribadi', amountText: '-Rp1.110.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir Kas & Bank', amountText: 'Rp4.470.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset: Kas & Rekening Usaha', amountText: 'Rp4.470.000'),
        ReportLineSample(label: 'Aset: Piutang Pelanggan', amountText: 'Rp500.000'),
        ReportLineSample(label: 'Aset: Persediaan Bahan Baku', amountText: 'Rp2.450.000'),
        ReportLineSample(label: 'Aset: Peralatan Kedai', amountText: 'Rp11.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp19.120.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.600.000'),
        ReportLineSample(label: 'Modal Awal Pemilik', amountText: 'Rp13.220.000'),
        ReportLineSample(label: 'Laba Ditahan Periode Ini', amountText: 'Rp4.300.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp19.120.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'dari katalog',
      grossMarginText: '52,5%',
      netMarginText: '29,0%',
      runwayText: '1,9 bulan',
      granularityLabel: 'Harian',
      expenseBars: [
        TrendBarSample('M1', 2.9),
        TrendBarSample('M2', 3.1),
        TrendBarSample('M3', 3.4),
        TrendBarSample('M4', 3.5),
        TrendBarSample('M5', 3.7),
        TrendBarSample('M6', 3.9),
      ],
      marginBars: [
        TrendBarSample('M1', 27.6),
        TrendBarSample('M2', 28.0),
        TrendBarSample('M3', 28.5),
        TrendBarSample('M4', 28.9),
        TrendBarSample('M5', 29.2),
        TrendBarSample('M6', 29.5),
      ],
    ),
    ReportPeriodSample(
      id: 'okt2026',
      label: 'Okt 2026',
      dateRange: '1–31 Okt 2026',
      netProfitText: 'Rp4.050.000',
      netProfitDelta: 'Bulan acuan kuartal ini',
      netCashText: 'Rp2.680.000',
      netCashDelta: 'Saldo akhir kas Rp3.850.000',
      totalAssetsText: 'Rp17.850.000',
      balanceCheckText: 'Aset seimbang dengan Kewajiban + Modal',
      chartTitle: 'Tren Omzet Okt 2026',
      chartUnit: 'x Rp500 rb',
      chartMaxY: 8,
      bars: [
        TrendBarSample('M1', 3.5),
        TrendBarSample('M2', 4.0),
        TrendBarSample('M3', 4.2),
        TrendBarSample('M4', 4.5),
        TrendBarSample('M5', 4.8),
        TrendBarSample('M6', 4.6),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp13.600.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp6.450.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp7.150.000', isTotal: true),
        ReportLineSample(label: 'Belanja Kemasan & Gas', amountText: '-Rp760.000'),
        ReportLineSample(label: 'Listrik, Air, & Internet', amountText: '-Rp540.000'),
        ReportLineSample(label: 'Sewa Tempat (porsi bulanan)', amountText: '-Rp1.200.000'),
        ReportLineSample(label: 'Gaji & Bantuan Harian', amountText: '-Rp600.000'),
        ReportLineSample(label: 'Laba Bersih Usaha', amountText: 'Rp4.050.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal Kas & Bank', amountText: 'Rp1.170.000'),
        ReportLineSample(label: 'Masuk: Penjualan Tunai', amountText: '+Rp7.800.000', isPositive: true),
        ReportLineSample(label: 'Masuk: Pembayaran QRIS', amountText: '+Rp5.800.000', isPositive: true),
        ReportLineSample(label: 'Keluar: Belanja Bahan Baku', amountText: '-Rp6.520.000', isNegative: true),
        ReportLineSample(label: 'Keluar: Beban Operasional', amountText: '-Rp3.100.000', isNegative: true),
        ReportLineSample(label: 'Keluar: Pengambilan Pribadi', amountText: '-Rp1.300.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir Kas & Bank', amountText: 'Rp3.850.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset: Kas & Rekening Usaha', amountText: 'Rp3.850.000'),
        ReportLineSample(label: 'Aset: Piutang Pelanggan', amountText: 'Rp400.000'),
        ReportLineSample(label: 'Aset: Persediaan Bahan Baku', amountText: 'Rp2.100.000'),
        ReportLineSample(label: 'Aset: Peralatan Kedai', amountText: 'Rp11.500.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp17.850.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.800.000'),
        ReportLineSample(label: 'Modal Awal Pemilik', amountText: 'Rp12.000.000'),
        ReportLineSample(label: 'Laba Ditahan Periode Ini', amountText: 'Rp4.050.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp17.850.000', isTotal: true, isPositive: true),
      ],
    ),
    ReportPeriodSample(
      id: '3bulan',
      label: '3 Bulan',
      dateRange: 'Okt–Des 2026',
      netProfitText: 'Rp13.170.000',
      netProfitDelta: 'Tren positif 3 bulan berturut-turut',
      netCashText: 'Rp9.750.000',
      netCashDelta: 'Rata-rata arus kas +Rp3,25 jt / bulan',
      totalAssetsText: 'Rp21.650.000',
      balanceCheckText: 'Posisi akhir per 24 Des 2026',
      chartTitle: 'Tren Omzet 3 Bulan',
      chartUnit: 'x Rp3 jt',
      chartMaxY: 8,
      bars: [
        TrendBarSample('Okt', 4.5),
        TrendBarSample('Nov', 5.0),
        TrendBarSample('Des', 5.5),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp44.850.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp21.350.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp23.500.000', isTotal: true),
        ReportLineSample(label: 'Total Beban Operasional', amountText: '-Rp10.330.000'),
        ReportLineSample(label: 'Laba Bersih Usaha (3 Bulan)', amountText: 'Rp13.170.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal (1 Okt 2026)', amountText: 'Rp1.170.000'),
        ReportLineSample(label: 'Total Kas Masuk', amountText: '+Rp44.850.000', isPositive: true),
        ReportLineSample(label: 'Total Kas Keluar', amountText: '-Rp37.600.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir (24 Des 2026)', amountText: 'Rp8.420.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset Lancar (Kas, Piutang, Stok)', amountText: 'Rp11.950.000'),
        ReportLineSample(label: 'Aset Tetap (Peralatan Kedai)', amountText: 'Rp9.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp21.650.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Total Modal & Laba Ditahan', amountText: 'Rp20.300.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp21.650.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'dari katalog',
      grossMarginText: '52,4%',
      netMarginText: '29,4%',
      runwayText: '2,2 bulan',
      granularityLabel: 'Harian',
      expenseBars: [
        TrendBarSample('Okt', 3.2),
        TrendBarSample('Nov', 3.5),
        TrendBarSample('Des', 3.9),
      ],
      marginBars: [
        TrendBarSample('Okt', 29.8),
        TrendBarSample('Nov', 29.0),
        TrendBarSample('Des', 29.4),
      ],
    ),
    ReportPeriodSample(
      id: '7hari',
      label: '7 Hari',
      dateRange: '18–24 Des 2026',
      netProfitText: 'Rp1.260.000',
      netProfitDelta: '+9% dibanding 7 hari sebelumnya',
      netCashText: 'Rp1.080.000',
      netCashDelta: 'Saldo akhir kas Rp8.420.000',
      totalAssetsText: 'Rp21.650.000',
      balanceCheckText: 'Posisi per 24 Des 2026 • Aset seimbang',
      chartTitle: 'Tren 7 Hari Terakhir',
      chartUnit: 'x Rp100 rb',
      chartMaxY: 8,
      bars: [
        TrendBarSample('18', 5.4),
        TrendBarSample('19', 5.9),
        TrendBarSample('20', 6.4),
        TrendBarSample('21', 7.1),
        TrendBarSample('22', 5.8),
        TrendBarSample('23', 6.6),
        TrendBarSample('24', 7.4),
      ],
      expenseBars: [
        TrendBarSample('18', 3.1),
        TrendBarSample('19', 3.3),
        TrendBarSample('20', 3.8),
        TrendBarSample('21', 4.0),
        TrendBarSample('22', 3.4),
        TrendBarSample('23', 3.7),
        TrendBarSample('24', 4.1),
      ],
      marginBars: [
        TrendBarSample('18', 27.5),
        TrendBarSample('19', 28.4),
        TrendBarSample('20', 29.0),
        TrendBarSample('21', 30.2),
        TrendBarSample('22', 28.1),
        TrendBarSample('23', 29.5),
        TrendBarSample('24', 30.8),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp4.460.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp2.110.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp2.350.000', isTotal: true),
        ReportLineSample(label: 'Beban Operasional (7 Hari)', amountText: '-Rp1.090.000'),
        ReportLineSample(label: 'Laba Bersih Usaha', amountText: 'Rp1.260.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal (18 Des 2026)', amountText: 'Rp7.340.000'),
        ReportLineSample(label: 'Total Kas Masuk', amountText: '+Rp4.460.000', isPositive: true),
        ReportLineSample(label: 'Total Kas Keluar', amountText: '-Rp3.380.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir (24 Des 2026)', amountText: 'Rp8.420.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset: Kas & Rekening Usaha', amountText: 'Rp8.420.000'),
        ReportLineSample(label: 'Aset: Piutang & Persediaan', amountText: 'Rp3.530.000'),
        ReportLineSample(label: 'Aset: Peralatan Kedai', amountText: 'Rp9.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp21.650.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Modal & Laba Ditahan', amountText: 'Rp20.300.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp21.650.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'dari katalog',
      grossMarginText: '52,7%',
      netMarginText: '28,3%',
      runwayText: '2,2 bulan',
      granularityLabel: 'Harian',
    ),
    ReportPeriodSample(
      id: '30hari',
      label: '30 Hari',
      dateRange: '25 Nov–24 Des 2026',
      netProfitText: 'Rp5.180.000',
      netProfitDelta: '+10% dibanding 30 hari sebelumnya',
      netCashText: 'Rp4.240.000',
      netCashDelta: 'Saldo akhir kas Rp8.420.000',
      totalAssetsText: 'Rp21.650.000',
      balanceCheckText: 'Posisi per 24 Des 2026 • Aset seimbang',
      chartTitle: 'Tren 30 Hari Terakhir',
      chartUnit: 'x Rp500 rb',
      chartMaxY: 8,
      bars: [
        TrendBarSample('H1', 5.0),
        TrendBarSample('H6', 5.4),
        TrendBarSample('H12', 6.0),
        TrendBarSample('H18', 6.3),
        TrendBarSample('H24', 6.8),
        TrendBarSample('H30', 7.3),
      ],
      expenseBars: [
        TrendBarSample('H1', 3.4),
        TrendBarSample('H6', 3.6),
        TrendBarSample('H12', 3.9),
        TrendBarSample('H18', 4.1),
        TrendBarSample('H24', 4.2),
        TrendBarSample('H30', 4.4),
      ],
      marginBars: [
        TrendBarSample('H1', 28.0),
        TrendBarSample('H6', 28.5),
        TrendBarSample('H12', 29.1),
        TrendBarSample('H18', 29.4),
        TrendBarSample('H24', 29.8),
        TrendBarSample('H30', 30.1),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp17.650.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp8.420.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp9.230.000', isTotal: true),
        ReportLineSample(label: 'Total Beban Operasional', amountText: '-Rp4.050.000'),
        ReportLineSample(label: 'Laba Bersih Usaha', amountText: 'Rp5.180.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal (25 Nov 2026)', amountText: 'Rp4.180.000'),
        ReportLineSample(label: 'Total Kas Masuk', amountText: '+Rp17.650.000', isPositive: true),
        ReportLineSample(label: 'Total Kas Keluar', amountText: '-Rp13.410.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir (24 Des 2026)', amountText: 'Rp8.420.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset Lancar (Kas, Piutang, Stok)', amountText: 'Rp11.950.000'),
        ReportLineSample(label: 'Aset Tetap (Peralatan Kedai)', amountText: 'Rp9.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp21.650.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Modal & Laba Ditahan', amountText: 'Rp20.300.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp21.650.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'dari katalog',
      grossMarginText: '52,3%',
      netMarginText: '29,3%',
      runwayText: '2,1 bulan',
      granularityLabel: 'Harian',
    ),
    ReportPeriodSample(
      id: '6bulan',
      label: '6 Bulan',
      dateRange: 'Jul–Des 2026',
      netProfitText: 'Rp24.600.000',
      netProfitDelta: '+18% dibanding semester sebelumnya',
      netCashText: 'Rp17.900.000',
      netCashDelta: 'Rata-rata arus kas +Rp2,98 jt / bulan',
      totalAssetsText: 'Rp21.650.000',
      balanceCheckText: 'Posisi akhir per 24 Des 2026',
      chartTitle: 'Tren 6 Bulan (Mingguan)',
      chartUnit: 'x Rp2 jt',
      chartMaxY: 9,
      bars: [
        TrendBarSample('Jul', 5.2),
        TrendBarSample('Agu', 5.8),
        TrendBarSample('Sep', 6.1),
        TrendBarSample('Okt', 6.8),
        TrendBarSample('Nov', 7.4),
        TrendBarSample('Des', 8.2),
      ],
      expenseBars: [
        TrendBarSample('Jul', 3.7),
        TrendBarSample('Agu', 4.1),
        TrendBarSample('Sep', 4.3),
        TrendBarSample('Okt', 4.7),
        TrendBarSample('Nov', 5.1),
        TrendBarSample('Des', 5.5),
      ],
      marginBars: [
        TrendBarSample('Jul', 26.5),
        TrendBarSample('Agu', 27.2),
        TrendBarSample('Sep', 27.8),
        TrendBarSample('Okt', 28.6),
        TrendBarSample('Nov', 29.0),
        TrendBarSample('Des', 29.4),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp85.400.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp41.200.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp44.200.000', isTotal: true),
        ReportLineSample(label: 'Total Beban Operasional', amountText: '-Rp19.600.000'),
        ReportLineSample(label: 'Laba Bersih Usaha (6 Bulan)', amountText: 'Rp24.600.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal (1 Jul 2026)', amountText: 'Rp950.000'),
        ReportLineSample(label: 'Total Kas Masuk', amountText: '+Rp85.400.000', isPositive: true),
        ReportLineSample(label: 'Total Kas Keluar', amountText: '-Rp77.930.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir (24 Des 2026)', amountText: 'Rp8.420.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset Lancar (Kas, Piutang, Stok)', amountText: 'Rp11.950.000'),
        ReportLineSample(label: 'Aset Tetap (Peralatan Kedai)', amountText: 'Rp9.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp21.650.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Total Modal & Laba Ditahan', amountText: 'Rp20.300.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp21.650.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'estimasi dari pembelian bahan',
      grossMarginText: '51,8%',
      netMarginText: '28,8%',
      runwayText: '2,3 bulan',
      granularityLabel: 'Mingguan',
    ),
    ReportPeriodSample(
      id: '1tahun',
      label: '1 Tahun',
      dateRange: 'Jan–Des 2026',
      netProfitText: 'Rp46.200.000',
      netProfitDelta: 'Pertumbuhan konsisten sepanjang tahun',
      netCashText: 'Rp33.400.000',
      netCashDelta: 'Rata-rata arus kas +Rp2,78 jt / bulan',
      totalAssetsText: 'Rp21.650.000',
      balanceCheckText: 'Posisi akhir per 24 Des 2026',
      chartTitle: 'Tren 1 Tahun (Bulanan)',
      chartUnit: 'x Rp3 jt',
      chartMaxY: 8,
      bars: [
        TrendBarSample('Q1', 3.4),
        TrendBarSample('Q2', 4.3),
        TrendBarSample('Q3', 5.4),
        TrendBarSample('Q4', 6.7),
      ],
      expenseBars: [
        TrendBarSample('Q1', 2.5),
        TrendBarSample('Q2', 3.1),
        TrendBarSample('Q3', 3.8),
        TrendBarSample('Q4', 4.5),
      ],
      marginBars: [
        TrendBarSample('Q1', 25.0),
        TrendBarSample('Q2', 26.8),
        TrendBarSample('Q3', 28.1),
        TrendBarSample('Q4', 29.4),
      ],
      profitLossLines: [
        ReportLineSample(label: 'Pendapatan Penjualan', amountText: 'Rp162.800.000', isPositive: true),
        ReportLineSample(label: 'Harga Pokok Penjualan (HPP)', amountText: '-Rp79.400.000', isNegative: true),
        ReportLineSample(label: 'Laba Kotor', amountText: 'Rp83.400.000', isTotal: true),
        ReportLineSample(label: 'Total Beban Operasional', amountText: '-Rp37.200.000'),
        ReportLineSample(label: 'Laba Bersih Usaha (1 Tahun)', amountText: 'Rp46.200.000', isTotal: true, isPositive: true),
      ],
      cashFlowLines: [
        ReportLineSample(label: 'Saldo Awal (1 Jan 2026)', amountText: 'Rp500.000'),
        ReportLineSample(label: 'Total Kas Masuk', amountText: '+Rp162.800.000', isPositive: true),
        ReportLineSample(label: 'Total Kas Keluar', amountText: '-Rp154.880.000', isNegative: true),
        ReportLineSample(label: 'Saldo Akhir (24 Des 2026)', amountText: 'Rp8.420.000', isTotal: true, isPositive: true),
      ],
      balanceSheetLines: [
        ReportLineSample(label: 'Aset Lancar (Kas, Piutang, Stok)', amountText: 'Rp11.950.000'),
        ReportLineSample(label: 'Aset Tetap (Peralatan Kedai)', amountText: 'Rp9.700.000'),
        ReportLineSample(label: 'Total Aset', amountText: 'Rp21.650.000', isTotal: true),
        ReportLineSample(label: 'Kewajiban: Utang Supplier', amountText: 'Rp1.350.000'),
        ReportLineSample(label: 'Total Modal & Laba Ditahan', amountText: 'Rp20.300.000'),
        ReportLineSample(label: 'Total Kewajiban & Modal', amountText: 'Rp21.650.000', isTotal: true, isPositive: true),
      ],
      hppMethodLabel: 'estimasi dari pembelian bahan',
      grossMarginText: '51,2%',
      netMarginText: '28,4%',
      runwayText: '2,4 bulan',
      granularityLabel: 'Bulanan',
    ),
  ];

  static const String pdfGeneratedDate = 'Dibuat pada 24 Des 2026 • Contoh Pratinjau';
  static const String pdfOwnerLine = 'Pemilik: Said • Usaha: Warung Kopi Senja';
}

// ---------------------------------------------------------------------------
// Data Statis Task 4 Tahap B: Diagnosis (7 indikator, BEP), Action Plan, Growth
// ---------------------------------------------------------------------------

class IndicatorDetailSample {
  const IndicatorDetailSample({
    required this.indicator,
    required this.summary,
    required this.tip,
    this.formulaPlainText =
        'Dihitung dari catatan transaksi bertag usaha pada periode evaluasi.',
    this.inputValuesText = 'Menggunakan ringkasan catatan 30 hari terakhir.',
    this.dataDateText = 'Data s.d. 24 Des 2026',
  });

  final IndicatorSample indicator;
  final String summary;
  final String tip;
  final String formulaPlainText;
  final String inputValuesText;
  final String dataDateText;
}

class GrowthGoalSample {
  const GrowthGoalSample({
    required this.id,
    required this.label,
    required this.icon,
    required this.description,
  });

  final String id;
  final String label;
  final IconData icon;
  final String description;
}

class GrowthStageSample {
  const GrowthStageSample({
    required this.stageNumber,
    required this.title,
    required this.duration,
    required this.summary,
  });

  final int stageNumber;
  final String title;
  final String duration;
  final String summary;
}

abstract final class BussnDummyData4B {
  static const ConfidenceSample diagnosisConfidence = ConfidenceSample(
    level: ConfidenceLevel.sedang,
    shortReason: 'Sedang: 28 hari data tercatat',
    suggestion:
        'Foto 6 struk belanja bahan lagi dan lanjutkan catatan 2 hari ke depan agar keyakinan naik ke Tinggi.',
    factors: [
      ConfidenceFactor('Hari pencatatan', '28 / 30 hari'),
      ConfidenceFactor('Bukti struk terverifikasi', '8 / 14 hari'),
      ConfidenceFactor('Pemisahan transaksi', '91% sudah ditag'),
      ConfidenceFactor('Resep produk aktif', '4 / 5 menu'),
    ],
  );

  static const List<IndicatorDetailSample> sevenIndicators = [
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '1. Konsistensi Pencatatan',
        score: 82,
        icon: Icons.edit_calendar_rounded,
      ),
      summary: 'Kamu mencatat transaksi hampir setiap hari selama 4 minggu terakhir.',
      tip: 'Pertahankan streak harian agar pola omzet mingguan makin jelas.',
      formulaPlainText:
          'Persentase hari yang dicatat dalam 30 hari terakhir, panjang streak, dan kelengkapan kategori serta tag.',
      inputValuesText: '28 dari 30 hari aktif • streak 12 hari • 91% bertag',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '2. Pemisahan Uang Usaha & Pribadi',
        score: 54,
        icon: Icons.account_balance_wallet_outlined,
      ),
      summary: 'Masih ada 3 transaksi pribadi yang sempat masuk dari rekening usaha.',
      tip: 'Gunakan fitur Tag Massal setelah impor mutasi CSV setiap minggu.',
      formulaPlainText:
          'Menilai status NIB, pemisahan rekening usaha, kelengkapan setup awal, dan porsi uang pribadi yang tercampur.',
      inputValuesText: 'NIB proses • 18% pengeluaran rekening usaha masih pribadi',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '3. Margin Kotor Produk',
        score: 68,
        icon: Icons.percent_rounded,
      ),
      summary: 'Sebagian besar menu sehat, namun 2 menu berada di bawah margin 20%.',
      tip: 'Tinjau takaran resep Matcha Latte Creamy dan Roti Bakar Cokelat Keju.',
      formulaPlainText:
          'Perbandingan untung kotor dan untung bersih terhadap omzet 30 hari terakhir.',
      inputValuesText: 'Omzet Rp16,4 jt • Margin kotor 52,1% • Margin bersih 29,4%',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '4. Ketersediaan Arus Kas',
        score: 76,
        icon: Icons.payments_outlined,
      ),
      summary: 'Arus kas bulan ini positif dan cukup menutup beban rutin bulanan.',
      tip: 'Sisihkan cadangan kas untuk belanja bahan baku 14 hari ke depan.',
      formulaPlainText:
          'Perbandingan kas masuk terhadap kas keluar dan berapa bulan saldo kas mampu bertahan (runway).',
      inputValuesText: 'Arus bersih +Rp3,95 jt • Saldo kas Rp8,42 jt • Runway 2,2 bln',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '5. Disiplin Stok & Bahan Baku',
        score: 61,
        icon: Icons.inventory_2_outlined,
      ),
      summary: 'Ada 2 bahan berstatus stok tipis dan 1 bahan minus perlu dicek.',
      tip: 'Foto struk belanja bahan sesaat setelah pembelian agar stok selalu mutakhir.',
      formulaPlainText:
          'Porsi biaya bahan baku dan operasional terhadap omzet serta ada tidaknya lonjakan biaya berat.',
      inputValuesText: 'Bahan baku 47,9% omzet • 1 lonjakan harga bahan terdeteksi',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '6. Stabilitas Omzet Mingguan',
        score: 71,
        icon: Icons.show_chart_rounded,
      ),
      summary: 'Penjualan akhir pekan naik stabil dibanding hari kerja.',
      tip: 'Coba paket promo ringan di Selasa–Rabu agar grafik lebih rata.',
      formulaPlainText:
          'Perbandingan kemampuan laba bulanan terhadap cicilan utang dan porsi utang dibanding aset.',
      inputValuesText: 'Laba Rp4,82 jt • Cicilan Rp450 rb/bln • Rasio utang 6,2%',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
    IndicatorDetailSample(
      indicator: IndicatorSample(
        name: '7. Kelengkapan Bukti & Struk',
        score: null,
        icon: Icons.receipt_long_outlined,
        requirementNote: 'Butuh minimal 14 hari arsip struk belanja terverifikasi.',
      ),
      summary: 'Baru terkumpul 8 hari arsip foto struk yang sudah dikonfirmasi.',
      tip: 'Foto 6 struk belanja bahan lagi untuk membuka penilaian indikator ini.',
      formulaPlainText:
          'Perbandingan omzet 30 hari terakhir terhadap 30 hari sebelumnya (butuh minimal 60 hari data & 14 hari bukti struk).',
      inputValuesText: 'Baru 28 hari data • 8 hari arsip struk terverifikasi',
      dataDateText: 'Data s.d. 24 Des 2026',
    ),
  ];

  // Titik impas (break-even point) — angka statis contoh
  static const String bepRevenueText = 'Rp5.200.000 / bulan';
  static const String bepUnitsText = '289 gelas / bulan (~10 gelas / hari)';
  static const String bepNote =
      'Berdasarkan contoh beban tetap Rp3.680.000/bulan dan rata-rata margin menu utama.';

  static const List<ActionSample> actionPlans = [
    ActionSample(
      id: 'act_1',
      title: 'Pisahkan rekening usaha & tandai transaksi pribadi',
      targetDate: 'Target: 31 Des 2026',
      status: ActionStatus.sedangJalan,
      isPriority: true,
      verifiedByData: false,
      icon: Icons.account_balance_wallet_outlined,
    ),
    ActionSample(
      id: 'act_2',
      title: 'Cek ulang resep Matcha Latte (margin 17%)',
      targetDate: 'Target: 3 Jan 2027',
      status: ActionStatus.belumMulai,
      isPriority: true,
      verifiedByData: false,
      icon: Icons.local_cafe_outlined,
    ),
    ActionSample(
      id: 'act_3',
      title: 'Foto 6 struk belanja bahan untuk arsip',
      targetDate: 'Target: 7 Jan 2027',
      status: ActionStatus.sedangJalan,
      isPriority: false,
      verifiedByData: false,
      icon: Icons.document_scanner_outlined,
    ),
    ActionSample(
      id: 'act_4',
      title: 'Rapikan stok minus Es Batu Kristal (-2 kg)',
      targetDate: 'Target: 26 Des 2026',
      status: ActionStatus.selesai,
      isPriority: false,
      verifiedByData: true,
      icon: Icons.inventory_2_outlined,
    ),
    ActionSample(
      id: 'act_5',
      title: 'Tinjau laporan Laba Rugi akhir bulan',
      targetDate: 'Target: 2 Jan 2027',
      status: ActionStatus.belumMulai,
      isPriority: false,
      verifiedByData: false,
      icon: Icons.bar_chart_rounded,
    ),
  ];

  static const List<GrowthGoalSample> growthGoals = [
    GrowthGoalSample(
      id: 'alat',
      label: 'Tambah alat',
      icon: Icons.blender_outlined,
      description: 'Percepat penyajian saat jam ramai dengan mesin tambahan.',
    ),
    GrowthGoalSample(
      id: 'stok',
      label: 'Stok grosir',
      icon: Icons.inventory_outlined,
      description: 'Turunkan biaya bahan baku per gelas lewat pembelian rutin.',
    ),
    GrowthGoalSample(
      id: 'booth',
      label: 'Rapikan booth',
      icon: Icons.storefront_outlined,
      description: 'Tingkatkan kenyamanan tempat agar pelanggan lebih betah.',
    ),
    GrowthGoalSample(
      id: 'cabang',
      label: 'Cabang mini',
      icon: Icons.add_business_outlined,
      description: 'Persiapkan titik jual kedua setelah catatan arus kas stabil.',
    ),
  ];

  static const List<String> growthCapitalRanges = [
    'Rp3–5 jt',
    'Rp5–10 jt',
    'Rp10–20 jt',
    '> Rp20 jt',
  ];

  static const List<GrowthStageSample> growthStages = [
    GrowthStageSample(
      stageNumber: 1,
      title: 'Rapikan Fondasi Catatan',
      duration: 'Minggu 1–2',
      summary:
          'Selesaikan pemisahan transaksi usaha vs pribadi dan pastikan semua stok tipis tercatat.',
    ),
    GrowthStageSample(
      stageNumber: 2,
      title: 'Kumpulkan Bukti Stabilitas',
      duration: 'Minggu 3–6',
      summary:
          'Jaga konsistensi foto struk, pantau margin minimal 20%, dan simpan ringkasan laporan PDF bulanan.',
    ),
    GrowthStageSample(
      stageNumber: 3,
      title: 'Eksekusi Bertahap Sesuai Tujuan',
      duration: 'Minggu 7–12',
      summary:
          'Jalankan prioritas modal dari tabungan usaha atau mitra pilihan dengan evaluasi arus kas tiap minggu.',
    ),
  ];
}

// ---------------------------------------------------------------------------
// Data Statis Task 4 Tahap C: Chat AI & Profil
// ---------------------------------------------------------------------------

class ChatMessageSample {
  const ChatMessageSample({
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
}

abstract final class BussnDummyData4C {
  static const List<String> quickPrompts = [
    'Kenapa skorku belum naik?',
    'Bagaimana cara menaikkan margin?',
    'Aku ingin buka cabang mini, apa yang perlu disiapkan?',
  ];

  static const Map<String, ChatMessageSample> cannedReplies = {
    'Kenapa skorku belum naik?': ChatMessageSample(
      isUser: false,
      text:
          'Saat ini skor kamu 72/100 (Cukup Siap). Dua hal yang paling menahan skor adalah pemisahan transaksi usaha vs pribadi (masih ada 3 transaksi tercampur) dan arsip struk baru 8/14 hari.',
      actionLabel: 'Buka Action Plan',
      actionRoute: '/action-plan',
    ),
    'Bagaimana cara menaikkan margin?': ChatMessageSample(
      isUser: false,
      text:
          'Ada 2 menu dengan margin di bawah 20%, yaitu Matcha Latte Creamy (17%) dan Roti Bakar Cokelat Keju (17%). Kamu bisa cek ulang takaran resep atau harga jual di katalog.',
      actionLabel: 'Cek Katalog & Resep',
      actionRoute: '/katalog',
    ),
    'Aku ingin buka cabang mini, apa yang perlu disiapkan?': ChatMessageSample(
      isUser: false,
      text:
          'Sebelum membuka titik kedua, pastikan arus kas stabil minimal 30 hari, resep semua menu sudah tercatat, dan stok tidak pernah minus. Kamu bisa lihat tahapannya di Growth Plan.',
      actionLabel: 'Lihat Growth Plan',
      actionRoute: '/growth',
    ),
  };

  static const ChatMessageSample defaultReply = ChatMessageSample(
    isUser: false,
    text:
        'Terima kasih sudah bertanya! Ini adalah balasan contoh tanpa koneksi AI asli. Kamu bisa mulai dari Action Plan atau cek ringkasan Diagnosis untuk langkah berikutnya.',
    actionLabel: 'Buka Diagnosis',
    actionRoute: '/diagnosis',
  );

  static const String profileHandle = '@kedaiminumansaid';
  static const String profileBusinessType = 'Makanan & Minuman';
  static const String profileDuration = '1–2 Tahun';
  static const String profileMonthlyRevenue = 'Rp10–20 jt / bulan';
  static const String profileBookkeeping = 'Rutin & mulai terpisah';
}
