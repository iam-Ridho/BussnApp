import 'package:material_ui/material_ui.dart';
import '../../domain/models/app_models.dart';
import '../dummy.dart';

/// 3 skenario skor, indikator, dan masalah tetap sesuai TASK_5.md.
/// Tanpa rumus skor sendiri — tim backend akan menggantinya dengan layanan penilaian server.
abstract final class DemoScenarios {
  static DiagnosisScenarioSnapshot forScenario(DemoScenario scenario) {
    switch (scenario) {
      case DemoScenario.hariPertama:
        return _hariPertama;
      case DemoScenario.minggu3:
        return _minggu3;
      case DemoScenario.bulan3:
        return _bulan3;
    }
  }

  static const DiagnosisScenarioSnapshot _hariPertama =
      DiagnosisScenarioSnapshot(
    scenario: DemoScenario.hariPertama,
    score: 48,
    scoreSummary:
        'Skor awal sementara dari profil usahamu. Catat transaksi rutin agar gambaran makin tajam.',
    streakLabel: '1 hari',
    streakNote: 'Hari pertama mulai mencatat!',
    confidence: ConfidenceSample(
      level: ConfidenceLevel.rendah,
      shortReason: 'Rendah: 1 hari data tercatat',
      suggestion:
          'Catat penjualan harian dan foto minimal 3 struk minggu ini untuk menaikkan keyakinan.',
      factors: [
        ConfidenceFactor('Hari pencatatan', '1 / 30 hari'),
        ConfidenceFactor('Bukti struk terverifikasi', '0 / 14 hari'),
        ConfidenceFactor('Pemisahan transaksi', 'Belum ada data'),
        ConfidenceFactor('Resep produk aktif', '1 / 5 menu'),
      ],
    ),
    indicators: [
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '1. Konsistensi Pencatatan',
          score: 42,
          icon: Icons.edit_calendar_rounded,
        ),
        summary: 'Kamu baru memulai catatan hari pertama.',
        tip: 'Biasakan catat penjualan cepat atau rekap tiap malam sebelum tutup.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '2. Pemisahan Uang Usaha & Pribadi',
          score: 45,
          icon: Icons.account_balance_wallet_outlined,
        ),
        summary: 'Rekening usaha dan pribadi baru mulai dipetakan saat setup.',
        tip: 'Tandai setiap pengeluaran dengan tag Usaha atau Pribadi sejak hari pertama.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '3. Margin Kotor Produk',
          score: 52,
          icon: Icons.percent_rounded,
        ),
        summary: 'Baru sebagian menu yang memiliki perkiraan resep dan HPP.',
        tip: 'Lengkapi resep 3 menu terlaris di Katalog & Resep.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '4. Ketersediaan Arus Kas',
          score: null,
          icon: Icons.payments_outlined,
          requirementNote: 'Butuh minimal 7 hari catatan arus kas.',
        ),
        summary: 'Belum cukup hari transaksi untuk membaca pola kas masuk-keluar.',
        tip: 'Catat pemasukan dan belanja selama 7 hari berturut-turut.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '5. Disiplin Stok & Bahan Baku',
          score: null,
          icon: Icons.inventory_2_outlined,
          requirementNote: 'Butuh minimal 3 struk belanja bahan.',
        ),
        summary: 'Belum ada pembaruan stok dari struk belanja.',
        tip: 'Foto struk setiap kali membeli bahan baku di toko atau pasar.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '6. Stabilitas Omzet Mingguan',
          score: null,
          icon: Icons.show_chart_rounded,
          requirementNote: 'Butuh minimal 14 hari catatan penjualan.',
        ),
        summary: 'Pola omzet mingguan akan terbaca setelah 2 minggu pencatatan.',
        tip: 'Gunakan Rekap Harian bila kedai sedang terlalu ramai.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '7. Kelengkapan Bukti & Struk',
          score: null,
          icon: Icons.receipt_long_outlined,
          requirementNote: 'Butuh minimal 14 hari arsip struk terverifikasi.',
        ),
        summary: 'Belum ada arsip foto struk tersimpan.',
        tip: 'Mulai foto struk belanja pertama lewat menu Catat.',
      ),
    ],
    bepRevenueText: 'Rp4.900.000 / bulan',
    bepUnitsText: '272 gelas / bulan (~9 gelas / hari)',
    bepNote: 'Perkiraan awal berdasarkan profil usaha saat setup pertama.',
    problems: [
      ProblemSample(
        title: 'Belum ada arsip struk belanja',
        triggerText: '0 struk terverifikasi',
        severity: ProblemSeverity.tinggi,
        description:
            'Foto struk belanja bahan baku membantu memperbarui stok dan memperkuat catatan usahamu.',
      ),
      ProblemSample(
        title: 'Resep menu utama belum lengkap',
        triggerText: 'Baru 1 menu punya resep',
        severity: ProblemSeverity.sedang,
        description:
            'Tambahkan resep di Katalog agar untung per gelas terlihat jelas.',
      ),
    ],
    growthUnlocked: false,
    growthUnlockReason:
        'Skenario Hari pertama: butuh minimal 30 hari catatan & skor 75 (keyakinan Tinggi) untuk rekomendasi Growth Plan.',
    dataDays: 1,
    isProvisional: true,
    scoredIndicatorCount: 3,
    monthlyScoreTrend: [],
    bepDailyAverageText: 'Rp125.000 / hari',
    bepSafetyRatioText: '0,8x (Di bawah titik impas)',
    bepBelowSafe: true,
    anomalies: [],
    narrative: NarrativeExplanationSample(
      aiText:
          'Ini adalah diagnosis awal dari profil usahamu (skor sementara 48/100 dari 3 indikator). Catat transaksi rutin dan foto struk belanja bahan agar 4 indikator lainnya terbuka dan gambarmu makin akurat.',
      fallbackText:
          'Skor sementara 48/100 (Perlu Perbaikan) dengan keyakinan Rendah dari 1 hari data (3 dari 7 indikator). Lengkapi catatan penjualan dan struk belanja terlebih dahulu.',
    ),
  );

  static const DiagnosisScenarioSnapshot _minggu3 = DiagnosisScenarioSnapshot(
    scenario: DemoScenario.minggu3,
    score: 72,
    scoreSummary:
        'Masih ada beberapa hal yang bisa ditingkatkan agar bisnismu lebih siap berkembang.',
    streakLabel: '12 hari',
    streakNote: 'Terjaga sejak 12 Des',
    confidence: BussnDummyData4B.diagnosisConfidence,
    indicators: BussnDummyData4B.sevenIndicators,
    bepRevenueText: BussnDummyData4B.bepRevenueText,
    bepUnitsText: BussnDummyData4B.bepUnitsText,
    bepNote: BussnDummyData4B.bepNote,
    problems: BussnDummy.homeTopProblems,
    growthUnlocked: false,
    growthUnlockReason:
        'Skenario Minggu 3: skor 72/100 dan baru 28/30 hari data. Selesaikan langkah perbaikan dulu sebelum masuk Growth Plan.',
    dataDays: 28,
    isProvisional: false,
    scoredIndicatorCount: 6,
    monthlyScoreTrend: [
      TrendBarSample('Des', 72),
    ],
    bepDailyAverageText: 'Rp683.000 / hari',
    bepSafetyRatioText: '3,9x (Aman)',
    bepBelowSafe: false,
    anomalies: [
      AnomalyAlertSample(
        id: 'anom_a02_susu',
        ruleId: 'A02',
        title: 'Harga Susu UHT Full Cream 1 L melonjak +18%',
        oldValueText: 'Median lama: Rp15.250 / kotak',
        newValueText: 'Struk baru: Rp18.000 / kotak',
        merchantOrCategory: 'Toko Bahan Jaya Samarinda',
        severity: ProblemSeverity.tinggi,
        detectedDateText: '23 Des 2026',
      ),
      AnomalyAlertSample(
        id: 'anom_a01_kemasan',
        ruleId: 'A01',
        title: 'Biaya Kemasan 7 hari terakhir naik 1,6x rata-rata',
        oldValueText: 'Rata-rata 4 minggu: Rp210.000 / mgg',
        newValueText: '7 hari terakhir: Rp340.000',
        merchantOrCategory: 'Kategori Kemasan & Gas',
        severity: ProblemSeverity.sedang,
        detectedDateText: '24 Des 2026',
      ),
    ],
    narrative: NarrativeExplanationSample(
      aiText:
          'Dalam 28 hari terakhir, skor kesiapan usahamu mencapai 72/100 (Cukup Siap) dengan laba bersih Rp4,82 juta. Fokus tercepat untuk naik di atas 75 adalah memisahkan 3 transaksi pribadi dan memeriksa kenaikan harga Susu UHT di Toko Bahan Jaya.',
      fallbackText:
          'Skor kesiapan usaha 72/100 (Cukup Siap) dengan keyakinan Sedang dari 28 hari data. Prioritas perbaikan: pisahkan transaksi pribadi (R03) dan cek margin produk (R11).',
    ),
  );

  static const DiagnosisScenarioSnapshot _bulan3 = DiagnosisScenarioSnapshot(
    scenario: DemoScenario.bulan3,
    score: 84,
    scoreSummary:
        'Catatan keuangan dan stokmu sudah rapi dan konsisten. Kamu siap merencanakan pertumbuhan bertahap.',
    streakLabel: '45 hari',
    streakNote: 'Konsisten 3 bulan penuh',
    confidence: ConfidenceSample(
      level: ConfidenceLevel.tinggi,
      shortReason: 'Tinggi: 90 hari data tercatat',
      suggestion:
          'Pertahankan kebiasaan foto struk dan tinjau laporan bulanan setiap akhir bulan.',
      factors: [
        ConfidenceFactor('Hari pencatatan', '90 / 90 hari'),
        ConfidenceFactor('Bukti struk terverifikasi', '42 hari struk'),
        ConfidenceFactor('Pemisahan transaksi', '98% sudah ditag'),
        ConfidenceFactor('Resep produk aktif', '5 / 5 menu'),
      ],
    ),
    indicators: [
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '1. Konsistensi Pencatatan',
          score: 92,
          icon: Icons.edit_calendar_rounded,
        ),
        summary: 'Catatan penjualan dan pengeluaran lengkap selama 3 bulan berturut-turut.',
        tip: 'Lanjutkan kebiasaan rekap malam agar tren musiman makin terlihat.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '2. Pemisahan Uang Usaha & Pribadi',
          score: 86,
          icon: Icons.account_balance_wallet_outlined,
        ),
        summary: '98% transaksi sudah bertag Usaha atau Pribadi dengan rekening terpisah.',
        tip: 'Tetapkan jadwal pengambilan gaji pemilik tetap tiap bulan.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '3. Margin Kotor Produk',
          score: 81,
          icon: Icons.percent_rounded,
        ),
        summary: 'Seluruh menu utama kini memiliki margin sehat di atas 25%.',
        tip: 'Pantau harga susu dan kemasan tiap kali foto struk baru.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '4. Ketersediaan Arus Kas',
          score: 85,
          icon: Icons.payments_outlined,
        ),
        summary: 'Saldo kas cukup menutup operasional dan cadangan bahan 3 minggu.',
        tip: 'Sisihkan sebagian laba bersih ke pos dana pengembangan alat.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '5. Disiplin Stok & Bahan Baku',
          score: 80,
          icon: Icons.inventory_2_outlined,
        ),
        summary: 'Tidak ada stok minus dan pembelian bahan tercatat rapi.',
        tip: 'Cek ulang batas stok tipis saat penjualan akhir pekan naik.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '6. Stabilitas Omzet Mingguan',
          score: 82,
          icon: Icons.show_chart_rounded,
        ),
        summary: 'Omzet tumbuh stabil 3 bulan terakhir dengan fluktuasi ringan.',
        tip: 'Pertahankan paket promo hari kerja untuk menjaga arus pengunjung.',
      ),
      IndicatorDetailSample(
        indicator: IndicatorSample(
          name: '7. Kelengkapan Bukti & Struk',
          score: 84,
          icon: Icons.receipt_long_outlined,
        ),
        summary: '42 hari arsip foto struk telah dikonfirmasi dengan rapi.',
        tip: 'Simpan laporan PDF bulanan sebagai dokumentasi perkembangan usaha.',
      ),
    ],
    bepRevenueText: 'Rp5.400.000 / bulan',
    bepUnitsText: '285 gelas / bulan (~10 gelas / hari)',
    bepNote:
        'Omzet bulan ke-3 sudah melampaui titik impas sejak pertengahan bulan.',
    problems: [
      ProblemSample(
        title: 'Siapkan dana cadangan perbaikan alat',
        triggerText: 'Pos cadangan 5% laba',
        severity: ProblemSeverity.rendah,
        description:
            'Karena operasional sudah stabil, menyisihkan dana perawatan alat menjaga arus kas tetap aman.',
      ),
    ],
    growthUnlocked: true,
    growthUnlockReason:
        'Skenario Bulan 3: 90 hari data & skor 84/100 — Growth Plan sudah terbuka penuh!',
    dataDays: 90,
    isProvisional: false,
    scoredIndicatorCount: 7,
    monthlyScoreTrend: [
      TrendBarSample('Okt', 66),
      TrendBarSample('Nov', 74),
      TrendBarSample('Des', 84),
    ],
    bepDailyAverageText: 'Rp740.000 / hari',
    bepSafetyRatioText: '4,1x (Aman)',
    bepBelowSafe: false,
    anomalies: [],
    narrative: NarrativeExplanationSample(
      aiText:
          'Usahamu menunjukkan tren kuat: skor naik bertahap dari 66 (Okt) ke 74 (Nov) hingga 84/100 di Des dengan keyakinan Tinggi (90 hari data). Seluruh 7 indikator sudah aktif dan siap menyusun rencana pertumbuhan bertahap.',
      fallbackText:
          'Skor kesiapan usaha 84/100 (Siap Berkembang) dengan keyakinan Tinggi dari 90 hari data. Seluruh 7 indikator aktif dan tidak ada masalah prioritas Tinggi.',
    ),
  );
}
