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
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_skeleton.dart';
import '../widgets/empty_state.dart';
import '../widgets/trend_chart_preview.dart';

enum ReportTabType { labaRugi, arusKas, neraca }

enum ReportViewState { isi, memuat, kosong }

/// Layar Laporan Keuangan terhubung ke ReportRepository via Riverpod.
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

  ReportPeriodSample _activePeriod(List<ReportPeriodSample> periods) =>
      periods[_periodIndex.clamp(0, periods.length - 1)];

  void _selectPeriod(int index) {
    if (_periodIndex == index) return;
    setState(() {
      _periodIndex = index;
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 20,
                      color: BussnColors.textPrimary,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Text(
                      'PDF',
                      style: BussnTypography.body14Medium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: BussnWarmCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.md,
            BussnSpacing.page,
            118,
          ),
          children: [
            // Pengalih 3 tab laporan: Laba Rugi, Arus Kas, Neraca
            Wrap(
              spacing: BussnSpacing.xs + 2,
              runSpacing: BussnSpacing.xs,
              children: [
                BussnChip(
                  label: 'Laba Rugi',
                  icon: Icons.trending_up_rounded,
                  selected: _tab == ReportTabType.labaRugi,
                  onTap: () => _selectTab(ReportTabType.labaRugi),
                ),
                BussnChip(
                  label: 'Arus Kas',
                  icon: Icons.account_balance_wallet_outlined,
                  selected: _tab == ReportTabType.arusKas,
                  onTap: () => _selectTab(ReportTabType.arusKas),
                ),
                BussnChip(
                  label: 'Neraca',
                  icon: Icons.balance_rounded,
                  selected: _tab == ReportTabType.neraca,
                  onTap: () => _selectTab(ReportTabType.neraca),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),

            // Pemilih periode + pengalih pratinjau keadaan (Isi / Memuat / Kosong)
            Text('Periode laporan', style: BussnTypography.caption12),
            const SizedBox(height: BussnSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < periods.length; i++) ...[
                    BussnChip(
                      label: periods[i].label,
                      selected: _periodIndex == i,
                      onTap: () => _selectPeriod(i),
                    ),
                    const SizedBox(width: BussnSpacing.xs + 2),
                  ],
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.sm),
            Wrap(
              spacing: BussnSpacing.xs + 2,
              runSpacing: BussnSpacing.xs,
              children: [
                BussnChip(
                  label: 'Isi',
                  selected: _viewState == ReportViewState.isi,
                  onTap: () => setState(() => _viewState = ReportViewState.isi),
                ),
                BussnChip(
                  label: 'Memuat',
                  selected: _viewState == ReportViewState.memuat,
                  onTap: () =>
                      setState(() => _viewState = ReportViewState.memuat),
                ),
                BussnChip(
                  label: 'Kosong',
                  selected: _viewState == ReportViewState.kosong,
                  onTap: () =>
                      setState(() => _viewState = ReportViewState.kosong),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.lg),

            if (_viewState == ReportViewState.memuat) ...[
              const BussnSkeletonCard(),
              const SizedBox(height: BussnSpacing.md),
              const BussnSkeletonCard(),
            ] else if (_viewState == ReportViewState.kosong) ...[
              EmptyState(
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
      IconData heroIcon,
      String sectionTitle,
      List<ReportLineSample> lines,
    ) = switch (_tab) {
      ReportTabType.labaRugi => (
        'Laba Bersih (${period.dateRange})',
        period.netProfitText,
        period.netProfitDelta,
        Icons.trending_up_rounded,
        'Rincian Laba Rugi',
        period.profitLossLines,
      ),
      ReportTabType.arusKas => (
        'Arus Kas Bersih (${period.dateRange})',
        period.netCashText,
        period.netCashDelta,
        Icons.account_balance_wallet_outlined,
        'Rincian Arus Kas',
        period.cashFlowLines,
      ),
      ReportTabType.neraca => (
        'Total Aset Usaha (${period.dateRange})',
        period.totalAssetsText,
        period.balanceCheckText,
        Icons.balance_rounded,
        'Rincian Neraca',
        period.balanceSheetLines,
      ),
    };

    return [
      // Kartu sorotan amber organik — kontras tinggi #1F2430 di atas #FFAF2A (8,44:1)
      BussnStaggeredEnter(
        index: 0,
        replayKey: _chartReplayKey,
        child: OrganicAmberCard(
          padding: const EdgeInsets.all(BussnSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: BussnColors.surface,
                      borderRadius: BussnRadius.chipAll,
                    ),
                    child: Icon(
                      heroIcon,
                      size: 20,
                      color: BussnColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.sm),
                  Expanded(
                    child: Text(
                      heroLabel,
                      style: BussnTypography.body14Medium.copyWith(
                        color: BussnColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.md),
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
              const SizedBox(height: BussnSpacing.xs),
              Text(
                heroCaption,
                style: BussnTypography.caption12.copyWith(
                  color: BussnColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),

      // Grafik tren beranimasi (fl_chart, 500 ms tumbuh dari sumbu)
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

      // Tabel rincian laporan di atas kartu krem tenang
      BussnStaggeredEnter(
        index: 2,
        replayKey: _chartReplayKey,
        child: Container(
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
              Text(sectionTitle, style: BussnTypography.title16),
              const SizedBox(height: BussnSpacing.xs),
              Text(
                'Angka contoh statis dari catatan usahamu.',
                style: BussnTypography.caption12,
              ),
              const SizedBox(height: BussnSpacing.md),
              for (int i = 0; i < lines.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: BussnSpacing.xs + 2,
                    ),
                    child: Divider(
                      color: lines[i].isTotal
                          ? BussnColors.borderStrong
                          : BussnColors.border,
                    ),
                  ),
                _ReportLineRow(line: lines[i]),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: BussnSpacing.lg),

      // Tombol menuju Pratinjau PDF (lengkap dengan DisclaimerBanner wajib)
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

class _ReportLineRow extends StatelessWidget {
  const _ReportLineRow({required this.line});

  final ReportLineSample line;

  @override
  Widget build(BuildContext context) {
    final amountColor = line.isPositive
        ? BussnColors.scoreGreenText
        : line.isNegative
            ? BussnColors.scoreRedText
            : BussnColors.textPrimary;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: line.isTotal ? 4 : 2),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: BussnSpacing.sm,
          runSpacing: 2,
          children: [
            Text(
              line.label,
              style: line.isTotal
                  ? BussnTypography.body14Medium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: BussnColors.textPrimary,
                    )
                  : BussnTypography.body14.copyWith(
                      color: BussnColors.textMuted,
                    ),
            ),
            Text(
              line.amountText,
              style: BussnTypography.tabular(
                BussnTypography.body14Medium.copyWith(
                  fontWeight: line.isTotal ? FontWeight.w800 : FontWeight.w600,
                  color: amountColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
