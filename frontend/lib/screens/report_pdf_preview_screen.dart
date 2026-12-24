import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/disclaimer_banner.dart';

/// Layar Pratinjau PDF Laporan Usaha terhubung ke ReportRepository via Riverpod.
/// Menampilkan ringkasan terbaru + DisclaimerBanner wajib + simulasi ekspor PDF berjeda.
class ReportPdfPreviewScreen extends ConsumerStatefulWidget {
  const ReportPdfPreviewScreen({
    super.key,
    this.periodId = 'des2026',
  });

  final String periodId;

  @override
  ConsumerState<ReportPdfPreviewScreen> createState() =>
      _ReportPdfPreviewScreenState();
}

class _ReportPdfPreviewScreenState
    extends ConsumerState<ReportPdfPreviewScreen> {
  bool _exporting = false;

  Future<void> _runExportPdf(String periodId) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    final outcome =
        await ref.read(bussnAppProvider.notifier).exportPdf(periodId);
    if (!mounted) return;
    setState(() => _exporting = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            'PDF tiruan siap: ${outcome.fileName} (${outcome.periodLabel}).',
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final p = appState.reportFor(widget.periodId);
    final score = appState.diagnosis.score;
    final tier = ScoreTier.fromScore(score);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau PDF'),
      ),
      body: BussnWarmCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.md,
            BussnSpacing.page,
            BussnSpacing.xxl,
          ),
          children: [
            BussnStaggeredEnter(
              index: 0,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.xl),
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.tileAll,
                  border: Border.all(color: BussnColors.borderStrong),
                  boxShadow: BussnShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: BussnSpacing.sm,
                      runSpacing: BussnSpacing.xs,
                      children: [
                        const BussnLogo(iconSize: 26),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.sm + 2,
                            vertical: BussnSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: BussnColors.primarySoft,
                            borderRadius: BussnRadius.pillAll,
                          ),
                          child: Text(
                            'Periode ${p.label}',
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.md),
                    Text(
                      'Ringkasan Laporan Usaha',
                      style: BussnTypography.h3_20,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pemilik: ${appState.auth.name} • Usaha: ${appState.profile.businessName}',
                      style: BussnTypography.body14.copyWith(
                        color: BussnColors.textMuted,
                      ),
                    ),
                    Text(
                      'Rentang: ${p.dateRange} • ${BussnDummyData4A.pdfGeneratedDate}',
                      style: BussnTypography.caption12,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: BussnSpacing.md),
                      child: Divider(color: BussnColors.borderStrong),
                    ),

                    _PdfSectionBlock(
                      title: '1. Laba Rugi Ringkas',
                      rows: [
                        p.profitLossLines.first,
                        p.profitLossLines[1],
                        p.profitLossLines.last,
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.md),
                    _PdfSectionBlock(
                      title: '2. Arus Kas Ringkas',
                      rows: [
                        p.cashFlowLines.first,
                        p.cashFlowLines.last,
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.md),
                    _PdfSectionBlock(
                      title: '3. Posisi Neraca',
                      rows: [
                        ReportLineSample(
                          label: 'Total Aset',
                          amountText: p.totalAssetsText,
                          isTotal: true,
                        ),
                        p.balanceSheetLines.last,
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.md),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(BussnSpacing.md),
                      decoration: BoxDecoration(
                        color: BussnColors.surfaceCard,
                        borderRadius: BussnRadius.inputAll,
                        border: Border.all(color: BussnColors.border),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: BussnSpacing.sm,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          Text(
                            'Skor Kesiapan Usaha',
                            style: BussnTypography.body14Medium,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.sm + 2,
                              vertical: BussnSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: tier.softBg,
                              borderRadius: BussnRadius.pillAll,
                            ),
                            child: Text(
                              '$score/100 • ${tier.label}',
                              style: BussnTypography.tabular(
                                BussnTypography.caption12.copyWith(
                                  color: tier.textColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: BussnSpacing.lg),

                    // Disclaimer wajib di layar PDF
                    const DisclaimerBanner(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.lg),

            BussnButton(
              label: 'Unduh PDF (Contoh)',
              loadingLabel: 'Menyiapkan dokumen PDF...',
              isLoading: _exporting,
              leadingIcon: Icons.download_rounded,
              onPressed: _exporting ? null : () => _runExportPdf(p.id),
            ),
            const SizedBox(height: BussnSpacing.sm),
            BussnButton(
              label: 'Kembali ke Laporan',
              variant: BussnButtonVariant.secondaryCream,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/laporan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PdfSectionBlock extends StatelessWidget {
  const _PdfSectionBlock({
    required this.title,
    required this.rows,
  });

  final String title;
  final List<ReportLineSample> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: BussnTypography.body14Medium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: BussnSpacing.xs),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: BussnSpacing.sm,
                runSpacing: 2,
                children: [
                  Text(
                    r.label,
                    style: BussnTypography.caption12.copyWith(
                      color: r.isTotal
                          ? BussnColors.textPrimary
                          : BussnColors.textMuted,
                      fontWeight: r.isTotal ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  Text(
                    r.amountText,
                    style: BussnTypography.tabular(
                      BussnTypography.caption12.copyWith(
                        color: BussnColors.textPrimary,
                        fontWeight: r.isTotal ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
