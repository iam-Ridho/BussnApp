import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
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

enum TrendSeriesType { omzet, pengeluaran, margin }

/// Layar Laporan Keuangan (PRD D-01 s.d. D-04):
/// segmented control indikator emas geser (Laba Rugi/Arus Kas/Neraca),
/// pemilih periode lengkap (7 hari, 30 hari, 90 hari/3 bulan, bulan kalender, 6 bulan, 1 tahun, rentang bebas),
/// label metode HPP, margin kotor & bersih, sorotan daya tahan kas (runway),
/// grafik tren interaktif (Omzet/Pengeluaran/Margin), dan buku besar HairlineGroup.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportTabType _tab = ReportTabType.labaRugi;
  ReportViewState _viewState = ReportViewState.isi;
  TrendSeriesType _series = TrendSeriesType.omzet;
  int _periodIndex = 0;
  ReportPeriodSample? _customPeriod;
  int _chartReplayKey = 0;

  ReportPeriodSample _activePeriod(List<ReportPeriodSample> periods) =>
      _customPeriod ?? periods[_periodIndex.clamp(0, periods.length - 1)];

  void _selectPeriod(int index) {
    if (_customPeriod == null && _periodIndex == index) return;
    setState(() {
      _customPeriod = null;
      _periodIndex = index;
      _chartReplayKey++;
    });
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime(2026, 12, 24);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025, 1, 1),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: now.subtract(const Duration(days: 13)),
        end: now,
      ),
      helpText: 'Pilih rentang tanggal laporan',
      confirmText: 'Terapkan',
      cancelText: 'Batal',
    );
    if (picked == null || !mounted) return;
    final loaded = await ref
        .read(bussnAppProvider.notifier)
        .loadCustomRangeReport(picked.start, picked.end);
    if (!mounted) return;
    setState(() {
      _customPeriod = loaded;
      _chartReplayKey++;
    });
  }

  void _selectTab(ReportTabType next) {
    if (_tab == next) return;
    setState(() {
      _tab = next;
      _chartReplayKey++;
    });
  }

  void _selectSeries(TrendSeriesType next) {
    if (_series == next) return;
    setState(() {
      _series = next;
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

            // 2. Periode pil ringkas Wrap (bulan kalender + 7h/30h/3bln/6bln/1thn + Rentang bebas)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (int i = 0; i < periods.length; i++)
                  _CompactPeriodPill(
                    label: periods[i].label,
                    selected: _customPeriod == null && _periodIndex == i,
                    onTap: () => _selectPeriod(i),
                  ),
                _CompactPeriodPill(
                  label: 'Rentang bebas',
                  selected: _customPeriod != null,
                  onTap: _pickCustomRange,
                ),
              ],
            ),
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
      // 1b. Ringkasan spesifik tab sesuai PRD D-01, D-02, D-03
      const SizedBox(height: BussnSpacing.md),
      if (_tab == ReportTabType.labaRugi)
        _ProfitLossMetaCard(period: period)
      else if (_tab == ReportTabType.arusKas)
        _CashRunwayCard(period: period)
      else
        _BalanceFormulaCard(period: period),
      const SizedBox(height: BussnSpacing.lg),

      // Grafik garis tren animasi kiri-ke-kanan + pemilih seri (Omzet / Pengeluaran / Margin)
      BussnStaggeredEnter(
        index: 1,
        replayKey: _chartReplayKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _CompactPeriodPill(
                  label: 'Omzet',
                  selected: _series == TrendSeriesType.omzet,
                  onTap: () => _selectSeries(TrendSeriesType.omzet),
                ),
                _CompactPeriodPill(
                  label: 'Pengeluaran',
                  selected: _series == TrendSeriesType.pengeluaran,
                  onTap: () => _selectSeries(TrendSeriesType.pengeluaran),
                ),
                _CompactPeriodPill(
                  label: 'Margin',
                  selected: _series == TrendSeriesType.margin,
                  onTap: () => _selectSeries(TrendSeriesType.margin),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.sm),
            _buildTrendChart(period),
          ],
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
              'Hanya transaksi bertag usaha yang dihitung dari catatan server.',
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

  Widget _buildTrendChart(ReportPeriodSample period) {
    final (
      List<TrendBarSample> bars,
      String title,
      String unit,
      double maxY,
    ) = switch (_series) {
      TrendSeriesType.omzet => (
        period.bars,
        period.chartTitle,
        period.chartUnit,
        period.chartMaxY,
      ),
      TrendSeriesType.pengeluaran => (
        period.expenseBars.isNotEmpty
            ? period.expenseBars
            : period.bars
                .map((b) => TrendBarSample(b.day, b.value * 0.65))
                .toList(),
        'Tren Pengeluaran (${period.label})',
        period.chartUnit,
        period.chartMaxY,
      ),
      TrendSeriesType.margin => (
        period.marginBars.isNotEmpty
            ? period.marginBars
            : period.bars
                .map((b) => TrendBarSample(b.day, 28.0))
                .toList(),
        'Tren Margin Bersih (${period.label})',
        '%',
        40.0,
      ),
    };

    return TrendChartPreview(
      bars: bars,
      replayKey: _chartReplayKey,
      title: title,
      unitLabel: unit,
      granularityLabel: period.granularityLabel,
      maxY: maxY,
    );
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

/// Kartu metadata Laba Rugi (PRD D-01): margin kotor, margin bersih, & label metode HPP.
class _ProfitLossMetaCard extends StatelessWidget {
  const _ProfitLossMetaCard({required this.period});

  final ReportPeriodSample period;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.md),
      decoration: BoxDecoration(
        color: BussnColors.surface,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(color: BussnColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricMiniTile(
                  label: 'Margin Kotor',
                  value: period.grossMarginText,
                ),
              ),
              const SizedBox(width: BussnSpacing.sm),
              Expanded(
                child: _MetricMiniTile(
                  label: 'Margin Bersih',
                  value: period.netMarginText,
                ),
              ),
            ],
          ),
          const SizedBox(height: BussnSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.sm + 2,
              vertical: BussnSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: BussnColors.bgWarm,
              borderRadius: BussnRadius.chipAll,
            ),
            child: Text(
              'Metode HPP: ${period.hppMethodLabel}',
              style: BussnTypography.caption12.copyWith(
                color: BussnColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricMiniTile extends StatelessWidget {
  const _MetricMiniTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: BussnColors.bgWarm,
        borderRadius: BussnRadius.inputAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: BussnTypography.caption12),
          const SizedBox(height: 2),
          Text(
            value,
            style: BussnTypography.tabular(
              BussnTypography.title16.copyWith(
                color: BussnColors.scoreGreenText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu Daya Tahan Kas / Runway (PRD D-02): menampilkan bulan (1 desimal) atau "tak terhingga".
class _CashRunwayCard extends StatelessWidget {
  const _CashRunwayCard({required this.period});

  final ReportPeriodSample period;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.md),
      decoration: BoxDecoration(
        color: BussnColors.surface,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(color: BussnColors.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(BussnSpacing.sm),
            decoration: BoxDecoration(
              color: BussnColors.primarySoft,
              borderRadius: BussnRadius.inputAll,
            ),
            child: const Icon(
              Icons.hourglass_bottom_rounded,
              size: 20,
              color: BussnColors.textPrimary,
            ),
          ),
          const SizedBox(width: BussnSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daya Tahan Kas (Runway)',
                  style: BussnTypography.caption12.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  period.runwayText,
                  style: BussnTypography.tabular(
                    BussnTypography.title16.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  period.runwayNote,
                  style: BussnTypography.caption12,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Strip keterangan persamaan Neraca Sederhana (PRD D-03).
class _BalanceFormulaCard extends StatelessWidget {
  const _BalanceFormulaCard({required this.period});

  final ReportPeriodSample period;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: BussnColors.bgWarm,
        borderRadius: BussnRadius.inputAll,
        border: Border.all(color: BussnColors.hairline),
      ),
      child: Text(
        'Posisi ${period.dateRange} • Aset = Kas + Nilai Stok + Aset Tetap • Modal = Aset - Utang',
        style: BussnTypography.caption12.copyWith(
          color: BussnColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
