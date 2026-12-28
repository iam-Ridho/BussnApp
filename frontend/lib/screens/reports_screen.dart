import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../data/remote/api_client.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/bussn_skeleton.dart';
import '../widgets/demo_mode_bar.dart';
import '../widgets/empty_state.dart';
import '../widgets/hairline_group.dart';
import '../widgets/trend_chart_preview.dart';

enum ReportTabType { labaRugi, arusKas, neraca }

enum ReportViewState { isi, memuat, kosong }

/// Layar Laporan Keuangan: segmented control indikator emas geser (Laba Rugi/Arus Kas/Neraca),
/// periode pil ringkas 1 baris Wrap, DemoModeBar ramping (hemat >=50% ruang atas),
/// hero 32 sp w800 + art, grafik garis animasi, dan buku besar dalam HairlineGroup.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportTabType _tab = ReportTabType.labaRugi;
  ReportViewState _viewState = ReportViewState.isi;
  int _periodIndex = 0;
  int _chartReplayKey = 0;
  bool _loadingRange = false;

  ReportPeriodSample _activePeriod(List<ReportPeriodSample> periods) =>
      periods[_periodIndex.clamp(0, periods.length - 1)];

  void _selectPeriod(int index) {
    if (_periodIndex == index) return;
    setState(() {
      _periodIndex = index;
      _chartReplayKey++;
    });
  }

  Future<void> _pickCustomRange() async {
    if (_loadingRange) return;
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: now.subtract(const Duration(days: 29)),
        end: now,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _loadingRange = true);
    try {
      await ref
          .read(bussnAppProvider.notifier)
          .fetchCustomReportRange(from: picked.start, to: picked.end);
      if (!mounted) return;
      final periods = ref.read(bussnAppProvider).reports;
      setState(() {
        _loadingRange = false;
        _periodIndex = periods.length - 1;
        _chartReplayKey++;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingRange = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BussnColors.darkAction,
            content: Text(
              'Gagal memuat rentang laporan: $e',
              style: BussnTypography.body14.copyWith(
                color: BussnColors.textOnDark,
              ),
            ),
          ),
        );
    }
  }

  void _selectTab(ReportTabType next) {
    if (_tab == next) return;
    setState(() {
      _tab = next;
      _chartReplayKey++;
    });
  }

  void _openCatatSheet() {
    showCatatPreviewSheet(
      context,
      onPickOption: (opt) {
        if (!mounted) return;
        switch (opt) {
          case 'Foto Struk Belanja':
            context.push('/catat/scan');
          case 'Penjualan Cepat':
            context.push('/catat/penjualan');
          case 'Pengeluaran Manual':
            context.push('/catat/pengeluaran');
          case 'Rekap Harian':
            context.push('/catat/rekap');
          case 'Impor Mutasi CSV':
            context.push('/catat/csv');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final periods = ref.watch(bussnAppProvider.select((s) => s.reports));
    final period = _activePeriod(periods);
    final viewIdx = switch (_viewState) {
      ReportViewState.isi => 0,
      ReportViewState.memuat => 1,
      ReportViewState.kosong => 2,
    };

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text('Laporan Usaha'),
        actions: [
          BussnPressable(
            onTap: () => context.push('/laporan/pdf?periode=${period.id}'),
            semanticLabel: 'Buka pratinjau laporan PDF',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: BussnSpacing.md),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.sm + 2,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: BussnColors.primarySoft,
                    borderRadius: BussnRadius.pillAll,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.picture_as_pdf_outlined,
                        size: 16,
                        color: BussnColors.textPrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'PDF',
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.topLeft,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.sm,
            BussnSpacing.page,
            118,
          ),
          children: [
            // 1. Segmented control indikator emas geser (Laba Rugi | Arus Kas | Neraca)
            _SlidingReportTabs(
              activeTab: _tab,
              onSelect: _selectTab,
            ),
            const SizedBox(height: BussnSpacing.sm + 2),

            // 2. Periode pil ringkas 1 baris Wrap (tanpa horizontal ScrollView tambahan)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (int i = 0; i < periods.length; i++)
                  _CompactPeriodPill(
                    label: periods[i].label,
                    selected: _periodIndex == i,
                    onTap: () => _selectPeriod(i),
                  ),
                if (!useDemoMode)
                  _CompactPeriodPill(
                    label: _loadingRange ? 'Memuat...' : 'Rentang Bebas',
                    selected: period.id.startsWith('custom:'),
                    onTap: _pickCustomRange,
                  ),
              ],
            ),
            if (useDemoMode) ...[
              const SizedBox(height: BussnSpacing.sm),

              // 3. Bar mode ramping (Isi | Memuat | Kosong)
              DemoModeBar(
                label: 'Mode',
                options: const ['Isi', 'Memuat', 'Kosong'],
                selectedIndex: viewIdx,
                onSelect: (idx) {
                  const states = [
                    ReportViewState.isi,
                    ReportViewState.memuat,
                    ReportViewState.kosong,
                  ];
                  setState(() => _viewState = states[idx]);
                },
              ),
            ],
            const SizedBox(height: BussnSpacing.md + 2),

            if (_viewState == ReportViewState.memuat) ...[
              const BussnSkeletonCard(),
              const SizedBox(height: BussnSpacing.md),
              const BussnSkeletonCard(),
            ] else if (_viewState == ReportViewState.kosong) ...[
              EmptyState(
                art: BussnArt.chartUp,
                title: 'Belum ada laporan di periode ini',
                message:
                    'Catat penjualan atau foto struk belanja terlebih dahulu agar ringkasan Laba Rugi, Arus Kas, dan Neraca otomatis tersusun.',
                actionLabel: 'Buka menu Catat',
                onAction: _openCatatSheet,
              ),
            ] else ...[
              ..._buildFilledReport(period),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BussnBottomNav(
        selectedIndex: 1,
        onSelectTab: (idx) {
          switch (idx) {
            case 0:
              context.go('/beranda');
            case 1:
              break;
            case 3:
              context.go('/diagnosis');
            case 4:
              context.go('/profil');
          }
        },
        onTapCatat: _openCatatSheet,
      ),
    );
  }

  List<Widget> _buildFilledReport(ReportPeriodSample period) {
    final (
      String heroLabel,
      String heroValue,
      String heroCaption,
      BussnArt heroArt,
      String sectionTitle,
      List<ReportLineSample> lines,
    ) = switch (_tab) {
      ReportTabType.labaRugi => (
        'Laba Bersih (${period.dateRange})',
        period.netProfitText,
        period.netProfitDelta,
        BussnArt.chartUp,
        'Rincian Laba Rugi',
        period.profitLossLines,
      ),
      ReportTabType.arusKas => (
        'Arus Kas Bersih (${period.dateRange})',
        period.netCashText,
        period.netCashDelta,
        BussnArt.coin,
        'Rincian Arus Kas',
        period.cashFlowLines,
      ),
      ReportTabType.neraca => (
        'Total Aset Usaha (${period.dateRange})',
        period.totalAssetsText,
        period.balanceCheckText,
        BussnArt.ledgerBook,
        'Rincian Neraca',
        period.balanceSheetLines,
      ),
    };

    return [
      // 1 OrganicAmberCard sorotan utama: angka 32 sp w800 + art 3D + pil delta
      BussnStaggeredEnter(
        index: 0,
        replayKey: _chartReplayKey,
        child: OrganicAmberCard(
          padding: const EdgeInsets.all(BussnSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heroLabel,
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.textPrimary.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: BussnSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        heroValue,
                        style: BussnTypography.tabular(
                          BussnTypography.h1_32.copyWith(
                            color: BussnColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: BussnSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BussnSpacing.sm + 2,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: BussnColors.surface.withValues(alpha: 0.88),
                        borderRadius: BussnRadius.pillAll,
                      ),
                      child: Text(
                        heroCaption,
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: BussnSpacing.md),
              BussnIllustration(art: heroArt, size: 68),
            ],
          ),
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),

      // Grafik garis tren animasi kiri-ke-kanan
      BussnStaggeredEnter(
        index: 1,
        replayKey: _chartReplayKey,
        child: TrendChartPreview(
          bars: period.bars,
          replayKey: _chartReplayKey,
          title: period.chartTitle,
          unitLabel: period.chartUnit,
          maxY: period.chartMaxY,
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),

      // Lembar buku besar rincian laporan dalam HairlineGroup bersih
      BussnStaggeredEnter(
        index: 2,
        replayKey: _chartReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sectionTitle, style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Ringkasan pembukuan otomatis dari catatan usahamu.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.sm + 2),
            HairlineGroup(
              children: [
                for (final line in lines) _ReportLedgerRow(line: line),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),

      BussnStaggeredEnter(
        index: 3,
        replayKey: _chartReplayKey,
        child: BussnButton(
          label: 'Lihat Pratinjau PDF',
          leadingIcon: Icons.picture_as_pdf_outlined,
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: () => context.push('/laporan/pdf?periode=${period.id}'),
        ),
      ),
      const SizedBox(height: BussnSpacing.sm),
      BussnButton(
        label: 'Buka Daftar Transaksi',
        variant: BussnButtonVariant.secondaryCream,
        leadingIcon: Icons.receipt_long_outlined,
        onPressed: () => context.push('/transaksi'),
      ),
    ];
  }
}

/// Segmented control 3 tab laporan dengan indikator emas yang bergeser mulus (`AnimatedAlign`).
class _SlidingReportTabs extends StatelessWidget {
  const _SlidingReportTabs({
    required this.activeTab,
    required this.onSelect,
  });

  final ReportTabType activeTab;
  final ValueChanged<ReportTabType> onSelect;

  static const _tabs = [
    (ReportTabType.labaRugi, 'Laba Rugi'),
    (ReportTabType.arusKas, 'Arus Kas'),
    (ReportTabType.neraca, 'Neraca'),
  ];

  @override
  Widget build(BuildContext context) {
    final idx = _tabs.indexWhere((t) => t.$1 == activeTab).clamp(0, 2);
    final alignX = -1.0 + idx * 1.0;
    final dur = BussnMotion.duration(context, const Duration(milliseconds: 220));

    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: BussnColors.surfaceNav,
        borderRadius: BussnRadius.pillAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(alignX, 0),
            duration: dur,
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: 1 / 3,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  gradient: BussnGradients.goldFace,
                  borderRadius: BussnRadius.pillAll,
                  boxShadow: const [
                    BoxShadow(
                      color: BussnColors.primaryLip,
                      offset: Offset(0, 2),
                      blurRadius: 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final item in _tabs)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      BussnMotion.lightHaptic();
                      onSelect(item.$1);
                    },
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            item.$2,
                            maxLines: 1,
                            style: BussnTypography.caption12.copyWith(
                              color: activeTab == item.$1
                                  ? BussnColors.textPrimary
                                  : BussnColors.textMuted,
                              fontWeight: activeTab == item.$1
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactPeriodPill extends StatelessWidget {
  const _CompactPeriodPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        BussnMotion.lightHaptic();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 38),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.md,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: selected ? BussnColors.darkAction : BussnColors.surface,
            borderRadius: BussnRadius.pillAll,
            border: Border.all(
              color: selected ? BussnColors.darkAction : BussnColors.border,
            ),
          ),
          child: Center(
            widthFactor: 1.0,
            child: Text(
              label,
              style: BussnTypography.caption12.copyWith(
                color: selected
                    ? BussnColors.textOnDark
                    : BussnColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris buku besar laporan: label kiri + nominal kanan sejajar tabular, baris total beraksen krem.
class _ReportLedgerRow extends StatelessWidget {
  const _ReportLedgerRow({required this.line});

  final ReportLineSample line;

  @override
  Widget build(BuildContext context) {
    final amountColor = line.isPositive
        ? BussnColors.scoreGreenText
        : line.isNegative
            ? BussnColors.scoreRedText
            : BussnColors.textPrimary;

    return Container(
      color: line.isTotal
          ? BussnColors.bgWarm.withValues(alpha: 0.72)
          : Colors.transparent,
      padding: EdgeInsets.symmetric(
        horizontal: BussnSpacing.lg,
        vertical: line.isTotal ? BussnSpacing.md + 2 : BussnSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              line.label,
              style: line.isTotal
                  ? BussnTypography.body14Medium.copyWith(
                      fontWeight: FontWeight.w800,
                      color: BussnColors.textPrimary,
                    )
                  : BussnTypography.body14.copyWith(
                      color: BussnColors.textMuted,
                    ),
            ),
          ),
          const SizedBox(width: BussnSpacing.sm),
          Text(
            line.amountText,
            textAlign: TextAlign.end,
            style: BussnTypography.tabular(
              BussnTypography.body14Medium.copyWith(
                fontWeight: line.isTotal ? FontWeight.w800 : FontWeight.w700,
                color: amountColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
