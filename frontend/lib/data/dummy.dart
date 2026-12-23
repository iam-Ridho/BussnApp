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
