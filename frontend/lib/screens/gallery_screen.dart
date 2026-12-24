import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/action_card.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/bussn_skeleton.dart';
import '../widgets/bussn_sunburst.dart';
import '../widgets/celebration_burst.dart';
import '../widgets/confidence_badge.dart';
import '../widgets/demo_mode_bar.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_banner_card.dart';
import '../widgets/hairline_group.dart';
import '../widgets/indicator_bar.dart';
import '../widgets/money_field.dart';
import '../widgets/problem_card.dart';
import '../widgets/receipt_card.dart';
import '../widgets/score_gauge.dart';
import '../widgets/trend_chart_preview.dart';
import '../widgets/yellow_field.dart';

/// Layar /galeri berisi seluruh komponen fondasi visual, gerak,
/// saklar kurangi animasi, dan tombol putar ulang animasi (Task 1).
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  int _replayKey = 0;
  int _receiptReplayKey = 0;
  int _selectedScoreIdx = 2; // Default 72 (Cukup Siap) sesuai 201423.png
  int _selectedNavIdx = 0;
  int _selectedFilterChip = 0;
  TransactionTag _selectedTag = TransactionTag.usaha;

  YellowFieldStatus _raguStatus = YellowFieldStatus.ragu;
  YellowFieldStatus _checkedStatus = YellowFieldStatus.sudahDicek;

  late List<ActionSample> _actions;
  final TextEditingController _moneyController =
      TextEditingController(text: '150.000');

  @override
  void initState() {
    super.initState();
    _actions = List<ActionSample>.from(BussnDummy.actionSamples);
  }

  @override
  void dispose() {
    _moneyController.dispose();
    super.dispose();
  }

  void _replayAllAnimations() {
    BussnMotion.lightHaptic();
    setState(() {
      _replayKey++;
      _receiptReplayKey++;
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            message,
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _toggleActionStatus(int index) {
    setState(() {
      final current = _actions[index];
      final nextStatus = current.status == ActionStatus.selesai
          ? ActionStatus.sedangJalan
          : ActionStatus.selesai;
      _actions[index] = ActionSample(
        id: current.id,
        title: current.title,
        targetDate: current.targetDate,
        status: nextStatus,
        isPriority: current.isPriority,
        verifiedByData: current.verifiedByData,
        icon: current.icon,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final motionNotifier = MotionPreferences.maybeOf(context);
    final isReduced = BussnMotion.isReduced(context);
    final activeScore = BussnDummy.scoreSamples[_selectedScoreIdx];

    return Scaffold(
      extendBody: true,
      body: BussnWarmCanvas(
        child: CustomScrollView(
          slivers: [
            // Header krem hangat bergaya Beranda 201637.png
            SliverToBoxAdapter(
              child: _GalleryHeader(
                selectedNavLabel: BussnNavTab.values[_selectedNavIdx].label,
                isReduced: isReduced,
                onToggleReduced: (val) {
                  if (motionNotifier != null) {
                    motionNotifier.value = val;
                  }
                },
                onReplay: _replayAllAnimations,
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.page,
                BussnSpacing.lg,
                BussnSpacing.page,
                116, // Ruang aman di atas navigasi bawah
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. ScoreGauge + ConfidenceBadge + DisclaimerBanner
                  BussnStaggeredEnter(
                    index: 0,
                    replayKey: _replayKey,
                    child: _GallerySection(
                      title: '1. Meteran Skor, Keyakinan & Disclaimer',
                      subtitle:
                          'Cincin 360° menghitung naik 600 ms. Pilih skor untuk cek 4 rentang warna + label teks.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScoreHeroCard(
                            score: activeScore.score,
                            summary: activeScore.summary,
                            replayKey: _replayKey,
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          Wrap(
                            spacing: BussnSpacing.sm,
                            runSpacing: BussnSpacing.xs,
                            children: [
                              for (int i = 0;
                                  i < BussnDummy.scoreSamples.length;
                                  i++)
                                BussnChip(
                                  label:
                                      '${BussnDummy.scoreSamples[i].score} • ${ScoreTier.fromScore(BussnDummy.scoreSamples[i].score).label}',
                                  selected: _selectedScoreIdx == i,
                                  onTap: () =>
                                      setState(() => _selectedScoreIdx = i),
                                ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.lg),
                          Text(
                            'ConfidenceBadge (ketuk untuk penjelasan)',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.sm),
                          for (final sample in BussnDummy.confidenceSamples) ...[
                            ConfidenceBadge(sample: sample),
                            const SizedBox(height: BussnSpacing.xs),
                          ],
                          const SizedBox(height: BussnSpacing.sm),
                          const DisclaimerBanner(),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 2. Tombol (4 keadaan + varian acuan + transisi layar)
                  BussnStaggeredEnter(
                    index: 1,
                    replayKey: _replayKey,
                    child: _GallerySection(
                      title: '2. Tombol & Transisi Layar',
                      subtitle:
                          'Menyusut ke skala 0,97 + haptik ringan (100 ms), tinggi minimal 48 dp.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BussnButton(
                            label: 'Mulai Readiness Check (Normal)',
                            trailingIcon: Icons.arrow_forward_rounded,
                            onPressed: () =>
                                _showSnack('Tombol normal ditekan.'),
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          BussnButton(
                            label: 'Keadaan Ditekan (Skala 0,97)',
                            forcePressedVisual: true,
                            onPressed: () =>
                                _showSnack('Pratinjau visual keadaan ditekan.'),
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          const BussnButton(
                            label: 'Simpan Catatan',
                            loadingLabel: 'Menyimpan catatan...',
                            isLoading: true,
                            onPressed: null,
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          const BussnButton(
                            label: 'Lanjut (Nonaktif)',
                            onPressed: null,
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: BussnButton(
                                  label: 'Kembali',
                                  variant: BussnButtonVariant.secondaryDark,
                                  onPressed: () => _showSnack('Tombol gelap.'),
                                ),
                              ),
                              const SizedBox(width: BussnSpacing.md),
                              Expanded(
                                child: BussnButton(
                                  label: 'Nanti saja',
                                  variant: BussnButtonVariant.secondaryCream,
                                  onPressed: () => _showSnack('Tombol krem.'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          BussnButton(
                            label: 'Uji pindah layar (geser & pudar 250 ms)',
                            variant: BussnButtonVariant.outline,
                            trailingIcon: Icons.open_in_new_rounded,
                            onPressed: () => context.push('/galeri/transisi'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 3. Input Rupiah & YellowField (OCR)
                  BussnStaggeredEnter(
                    index: 2,
                    replayKey: _replayKey,
                    child: _GallerySection(
                      title: '3. Input Rupiah & Kolom OCR (YellowField)',
                      subtitle:
                          'Gaya isian krem pasir #F3E8CD dan penanda ragu #FFF3C4.',
                      child: Container(
                        padding: const EdgeInsets.all(BussnSpacing.lg),
                        decoration: BoxDecoration(
                          color: BussnColors.surfaceCard,
                          borderRadius: BussnRadius.cardAll,
                          border: Border.all(color: BussnColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MoneyField(
                              label: 'Omzet hari ini (Input Rupiah)',
                              controller: _moneyController,
                              helperText:
                                  'Ketik angka untuk cek pemisah ribuan otomatis.',
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            const MoneyField(
                              label: 'Contoh validasi galat',
                              initialValue: '0',
                              errorText: 'Nominal harus lebih dari Rp0.',
                            ),
                            const SizedBox(height: BussnSpacing.lg),
                            const Divider(),
                            const SizedBox(height: BussnSpacing.lg),
                            const YellowField(
                              label: 'Nama toko (Status: ok)',
                              initialValue: 'Toko Bahan Jaya Samarinda',
                              status: YellowFieldStatus.ok,
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            YellowField(
                              label: 'Total struk (Status: ragu)',
                              initialValue: 'Rp395.000',
                              status: _raguStatus,
                              onStatusChanged: (next) {
                                setState(() => _raguStatus = next);
                                _showSnack(
                                  'Kolom ditandai sudah dicek.',
                                );
                              },
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            YellowField(
                              label: 'Tanggal belanja (Status: sudah dicek)',
                              initialValue: '23 Desember 2026',
                              status: _checkedStatus,
                              onStatusChanged: (next) =>
                                  setState(() => _checkedStatus = next),
                            ),
                            if (_raguStatus != YellowFieldStatus.ragu) ...[
                              const SizedBox(height: BussnSpacing.md),
                              BussnButton(
                                label: 'Kembalikan status ragu',
                                variant: BussnButtonVariant.outline,
                                onPressed: () => setState(
                                  () => _raguStatus = YellowFieldStatus.ragu,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 4. Chip Filter, TagChip, & PromptChip AI
                  BussnStaggeredEnter(
                    index: 3,
                    replayKey: _replayKey,
                    child: _GallerySection(
                      title: '4. Chip Filter, Tag Transaksi & Pertanyaan AI',
                      subtitle:
                          'Setiap chip punya ikon + teks dan area sentuh minimal 48 dp.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: BussnSpacing.sm,
                            runSpacing: BussnSpacing.xs,
                            children: [
                              for (int i = 0; i < 4; i++)
                                BussnChip(
                                  label: const [
                                    'Semua',
                                    'Prioritas',
                                    'Sedang jalan',
                                    'Selesai',
                                  ][i],
                                  selected: _selectedFilterChip == i,
                                  onTap: () =>
                                      setState(() => _selectedFilterChip = i),
                                ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          Text(
                            'Tag Transaksi',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Wrap(
                            spacing: BussnSpacing.sm,
                            runSpacing: BussnSpacing.xs,
                            children: [
                              for (final tag in TransactionTag.values)
                                TagChip(
                                  tag: tag,
                                  selected: _selectedTag == tag,
                                  onTap: () =>
                                      setState(() => _selectedTag = tag),
                                ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          Text(
                            'Chip Pertanyaan Cepat (Konsultasi AI)',
                            style: BussnTypography.body14Medium,
                          ),
                          const SizedBox(height: BussnSpacing.sm),
                          for (final prompt in BussnDummy.promptChips) ...[
                            PromptChip(
                              label: prompt,
                              onTap: () => _showSnack('Pertanyaan: "$prompt"'),
                            ),
                            const SizedBox(height: BussnSpacing.sm),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 5. IndicatorBar & Grafik fl_chart
                  BussnStaggeredEnter(
                    index: 4,
                    replayKey: _replayKey,
                    child: _GallerySection(
                      title: '5. IndicatorBar & Grafik Tumbuh (500 ms)',
                      subtitle:
                          'Indikator tanpa data cukup otomatis berwarna abu-krem dengan keterangan syarat.',
                      child: Column(
                        children: [
                          for (final item in BussnDummy.indicatorSamples) ...[
                            IndicatorBar(
                              indicator: item,
                              replayKey: _replayKey,
                            ),
                            const SizedBox(height: BussnSpacing.sm),
                          ],
                          const SizedBox(height: BussnSpacing.sm),
                          TrendChartPreview(
                            bars: BussnDummy.weeklyTrend,
                            replayKey: _replayKey,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 6. ProblemCard & ActionCard (Kartu Amber Organik)
                  BussnStaggeredEnter(
                    index: 5,
                    replayKey: _replayKey,
                    child: _GallerySection(
                      title: '6. ProblemCard & ActionCard',
                      subtitle:
                          'Kartu amber bermotif organik sesuai Detail Analisis & Action Plan (210759.png).',
                      child: Column(
                        children: [
                          for (final problem in BussnDummy.problemSamples) ...[
                            ProblemCard(
                              problem: problem,
                              onConvertToAction: () => _showSnack(
                                '"${problem.title}" ditambahkan ke daftar langkah.',
                              ),
                            ),
                            const SizedBox(height: BussnSpacing.md),
                          ],
                          const SizedBox(height: BussnSpacing.xs),
                          for (int i = 0; i < _actions.length; i++) ...[
                            ActionCard(
                              action: _actions[i],
                              onToggleComplete: () => _toggleActionStatus(i),
                            ),
                            const SizedBox(height: BussnSpacing.md),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 7. ReceiptCard + Animasi Berhasil Simpan (600 ms)
                  _GallerySection(
                    title: '7. ReceiptCard & Berhasil Simpan (600 ms)',
                    subtitle:
                        'Kartu bertepi sobekan khusus untuk struk dan ringkasan transaksi.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SaveSuccessReceiptBanner(
                          receipt: BussnDummy.receiptSample,
                          replayKey: _receiptReplayKey,
                        ),
                        const SizedBox(height: BussnSpacing.md),
                        BussnButton(
                          label: 'Putar ulang animasi simpan struk',
                          variant: BussnButtonVariant.secondaryCream,
                          leadingIcon: Icons.replay_rounded,
                          onPressed: () => setState(() => _receiptReplayKey++),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 8. EmptyState, Skeleton, & Keadaan Galat
                  _GallerySection(
                    title: '8. Keadaan Kosong, Memuat & Galat',
                    subtitle:
                        'Skeleton berhenti berkedip saat saklar Kurangi animasi aktif.',
                    child: Column(
                      children: [
                        EmptyState(
                          title: 'Belum ada catatan transaksi',
                          message:
                              'Laporan dan skormu tersusun otomatis begitu kamu mencatat transaksi pertama.',
                          actionLabel: 'Catat penjualan pertama',
                          onAction: () => showCatatPreviewSheet(
                            context,
                            onPickOption: (opt) =>
                                _showSnack('Menu dipilih: $opt'),
                          ),
                        ),
                        const SizedBox(height: BussnSpacing.md),
                        const BussnSkeletonCard(),
                        const SizedBox(height: BussnSpacing.md),
                        ErrorBannerCard(
                          title: 'Terlalu banyak percobaan',
                          message:
                              'Kamu telah melakukan 5 kali percobaan masuk yang tidak sesuai berturut-turut.',
                          emphasisText: 'Akun terkunci sementara selama 15 menit.',
                          retryLabel: 'Coba lagi nanti',
                          onRetry: () => _showSnack('Pratinjau tombol ulangi.'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 9. Ringkasan Token Warna & Skala Huruf
                  const _GallerySection(
                    title: '9. Token Warna & Skala Huruf Plus Jakarta Sans',
                    subtitle:
                        'Skala 12 / 14 / 16 / 20 / 24 / 32 / 48 dengan angka tabular.',
                    child: _TokenShowcaseCard(),
                  ),

                  const SizedBox(height: BussnSpacing.xl),

                  // 10. Komponen Poles Task 6 (Keycap, Sunburst, HairlineGroup, Celebration, Ilustrasi)
                  _GallerySection(
                    title: '10. Poles Visual Task 6 (Buku Kas Emas)',
                    subtitle:
                        'Keycap 3D, SunburstGlow, HairlineGroup, CelebrationBurst, DemoModeBar, & aset 3D clay/flat.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            const SizedBox(
                              width: 72,
                              height: 72,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SunburstGlow(
                                    size: 72,
                                    active: true,
                                    animateOnMount: true,
                                  ),
                                  Icon(
                                    Icons.home_rounded,
                                    size: 28,
                                    color: BussnColors.textPrimary,
                                  ),
                                ],
                              ),
                            ),
                            CelebrationBurst(
                              size: 64,
                              replayKey: _replayKey,
                            ),
                            const BussnIllustration(
                              art: BussnArt.store,
                              size: 56,
                              contactShadow: true,
                            ),
                            const BussnIllustration(
                              art: BussnArt.robot,
                              size: 56,
                              contactShadow: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: BussnSpacing.md),
                        DemoModeBar(
                          label: 'Simulasi',
                          options: const ['A', 'B', 'C'],
                          selectedIndex: _replayKey % 3,
                          onSelect: (_) => setState(() => _replayKey++),
                        ),
                        const SizedBox(height: BussnSpacing.md),
                        const HairlineGroup(
                          children: [
                            Padding(
                              padding: EdgeInsets.all(BussnSpacing.md),
                              child: Row(
                                children: [
                                  BussnIllustration(
                                    art: BussnArt.aspectKeuangan,
                                    size: 36,
                                  ),
                                  SizedBox(width: BussnSpacing.md),
                                  Expanded(
                                    child: Text(
                                      'HairlineGroup baris 1',
                                      style: BussnTypography.body14Medium,
                                    ),
                                  ),
                                  Text(
                                    'Rp120.000',
                                    style: BussnTypography.body14Medium,
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(BussnSpacing.md),
                              child: Row(
                                children: [
                                  BussnIllustration(
                                    art: BussnArt.aspectPertumbuhan,
                                    size: 36,
                                  ),
                                  SizedBox(width: BussnSpacing.md),
                                  Expanded(
                                    child: Text(
                                      'HairlineGroup baris 2',
                                      style: BussnTypography.body14Medium,
                                    ),
                                  ),
                                  Text(
                                    'Rp85.000',
                                    style: BussnTypography.body14Medium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BussnBottomNav(
        selectedIndex: _selectedNavIdx,
        onSelectTab: (idx) {
          setState(() => _selectedNavIdx = idx);
          _showSnack('Menu aktif: ${BussnNavTab.values[idx].label}');
        },
        onTapCatat: () {
          setState(() => _selectedNavIdx = 2);
          showCatatPreviewSheet(
            context,
            onPickOption: (opt) => _showSnack('Sheet Catat → $opt'),
          );
        },
      ),
    );
  }
}

/// Header krem melengkung (#F1E7D1) terinspirasi Beranda 201637.png + panel kontrol animasi.
class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({
    required this.selectedNavLabel,
    required this.isReduced,
    required this.onToggleReduced,
    required this.onReplay,
  });

  final String selectedNavLabel;
  final bool isReduced;
  final ValueChanged<bool> onToggleReduced;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Container(
      decoration: const BoxDecoration(
        color: BussnColors.surfaceNav,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: BussnShadows.tile,
      ),
      padding: EdgeInsets.fromLTRB(
        BussnSpacing.page,
        topPad + BussnSpacing.md,
        BussnSpacing.page,
        BussnSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BussnPressable(
                      onTap: () => context.canPop()
                          ? context.pop()
                          : context.go('/beranda'),
                      semanticLabel: 'Kembali dari Galeri',
                      child: const SizedBox(
                        width: BussnSpacing.touchMin,
                        height: BussnSpacing.touchMin,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: BussnColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const BussnLogo(),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.md,
                    vertical: BussnSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: BussnColors.bgWarm,
                    borderRadius: BussnRadius.pillAll,
                    border: Border.all(color: BussnColors.border),
                  ),
                  child: Text(
                    'Tab: $selectedNavLabel',
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: BussnSpacing.sm),
          Text(
            'Galeri Komponen',
            style: BussnTypography.h2_24,
          ),
          const SizedBox(height: BussnSpacing.xs),
          Text(
            'Fondasi visual, aksesibilitas, dan gerak BussnApp (Task 1).',
            style: BussnTypography.caption12.copyWith(fontSize: 13),
          ),
          const SizedBox(height: BussnSpacing.md),

          // Kartu kendali animasi (Saklar kurangi animasi + Putar ulang animasi)
          Container(
            padding: const EdgeInsets.all(BussnSpacing.md),
            decoration: BoxDecoration(
              color: BussnColors.bgWarm,
              borderRadius: BussnRadius.tileAll,
              border: Border.all(color: BussnColors.border),
            ),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BussnRadius.inputAll,
                  onTap: () => onToggleReduced(!isReduced),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: BussnSpacing.touchMin,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.motion_photos_off_rounded,
                          size: 20,
                          color: BussnColors.textPrimary,
                        ),
                        const SizedBox(width: BussnSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kurangi animasi',
                                style: BussnTypography.body14Medium,
                              ),
                              Text(
                                isReduced
                                    ? 'Aktif: langsung ke keadaan akhir'
                                    : 'Nonaktif: animasi 60 fps berjalan',
                                style: BussnTypography.caption12,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: isReduced,
                          onChanged: onToggleReduced,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: BussnSpacing.sm),
                BussnButton(
                  label: 'Putar ulang semua animasi',
                  leadingIcon: Icons.replay_rounded,
                  onPressed: onReplay,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GallerySection extends StatelessWidget {
  const _GallerySection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: BussnTypography.title16),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          subtitle,
          style: BussnTypography.caption12.copyWith(fontSize: 13),
        ),
        const SizedBox(height: BussnSpacing.md),
        child,
      ],
    );
  }
}

class _TokenShowcaseCard extends StatelessWidget {
  const _TokenShowcaseCard();

  @override
  Widget build(BuildContext context) {
    const swatches = [
      ('Primer', '#F5C242', BussnColors.primary, BussnColors.textPrimary),
      ('Amber', '#FFAF2A', BussnColors.amberCard, BussnColors.textPrimary),
      ('Pastel', '#FFE093', BussnColors.primarySoft, BussnColors.textPrimary),
      ('Krem', '#F7F3EA', BussnColors.bgWarm, BussnColors.textPrimary),
      ('Nav', '#F1E7D1', BussnColors.surfaceNav, BussnColors.textPrimary),
      ('Input', '#F3E8CD', BussnColors.surfaceInput, BussnColors.textPrimary),
      ('Teks', '#1F2430', BussnColors.textPrimary, BussnColors.textOnDark),
      ('Redup', '#565B66', BussnColors.textMuted, BussnColors.textOnDark),
      ('Merah', '#D64545', BussnColors.scoreRed, BussnColors.textOnDark),
      ('Oranye', '#EE8A2B', BussnColors.scoreOrange, BussnColors.textPrimary),
      ('Hijau', '#1F7A1D', BussnColors.scoreGreen, BussnColors.textOnDark),
      ('Ragu', '#FFF3C4', BussnColors.yellowFieldBg, BussnColors.textPrimary),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: BussnSpacing.sm,
            runSpacing: BussnSpacing.sm,
            children: [
              for (final s in swatches)
                Container(
                  width: 84,
                  padding: const EdgeInsets.all(BussnSpacing.sm),
                  decoration: BoxDecoration(
                    color: s.$3,
                    borderRadius: BussnRadius.chipAll,
                    border: Border.all(color: BussnColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.$1,
                        style: BussnTypography.caption12.copyWith(
                          color: s.$4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        s.$2,
                        style: BussnTypography.tabular(
                          BussnTypography.caption12.copyWith(
                            fontSize: 10,
                            color: s.$4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: BussnSpacing.lg),
          const Divider(),
          const SizedBox(height: BussnSpacing.md),
          const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('48 • Rp12.450.000', style: BussnTypography.display48),
          ),
          const SizedBox(height: BussnSpacing.xs),
          const Text('32 • 72% Siap', style: BussnTypography.h1_32),
          const Text('24 • Halo Said!', style: BussnTypography.h2_24),
          const Text('20 • Seberapa siap bisnismu?', style: BussnTypography.h3_20),
          const Text('16 • Yang akan kamu cek', style: BussnTypography.title16),
          const Text(
            '14 • Evaluasi kondisi usaha secara sederhana dan transparan.',
            style: BussnTypography.body14,
          ),
          const Text(
            '12 • Catatan diperbarui 23 Des 2026 • 1/5',
            style: BussnTypography.caption12,
          ),
        ],
      ),
    );
  }
}

/// Layar uji kecil untuk memastikan transisi pindah layar (geser & pudar 250 ms) bekerja
/// dan otomatis instan saat Kurangi animasi aktif.
class TransitionDemoScreen extends StatelessWidget {
  const TransitionDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isReduced = BussnMotion.isReduced(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Uji Transisi Layar'),
      ),
      body: BussnWarmCanvas(
        child: Padding(
          padding: const EdgeInsets.all(BussnSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.page),
                decoration: BoxDecoration(
                  color: BussnColors.surfaceCard,
                  borderRadius: BussnRadius.cardAll,
                  border: Border.all(color: BussnColors.border),
                  boxShadow: BussnShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isReduced
                          ? 'Mode Kurangi Animasi Aktif'
                          : 'Transisi Geser & Pudar 250 ms',
                      style: BussnTypography.h3_20,
                    ),
                    const SizedBox(height: BussnSpacing.sm),
                    Text(
                      isReduced
                          ? 'Layar ini muncul langsung tanpa efek geser karena saklar Kurangi animasi sedang aktif.'
                          : 'Layar ini masuk dengan gerak geser halus dan pudar selama 250 ms menggunakan BussnMotion.buildPage.',
                      style: BussnTypography.body14.copyWith(
                        color: BussnColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: BussnSpacing.lg),
                    BussnButton(
                      label: 'Kembali ke /galeri',
                      leadingIcon: Icons.arrow_back_rounded,
                      onPressed: () => context.pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
