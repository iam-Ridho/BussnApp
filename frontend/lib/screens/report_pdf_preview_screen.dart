import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import '../data/dummy.dart';
import '../data/remote/api_client.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/disclaimer_banner.dart';

/// Layar Pratinjau PDF Laporan Usaha: kertas putih berbayangan lembut,
/// kop dokumen dengan garis emas + logo + art PDF, masuk dengan skala 0,96→1 + fade.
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
    try {
      final outcome =
          await ref.read(bussnAppProvider.notifier).exportPdf(periodId);
      if (!mounted) return;
      setState(() => _exporting = false);

      if (!useDemoMode && outcome.pdfBytes != null) {
        await Printing.sharePdf(
          bytes: Uint8List.fromList(outcome.pdfBytes!),
          filename: outcome.fileName,
        );
        return;
      }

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
    } catch (e) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BussnColors.darkAction,
            content: Text(
              'Gagal membuat PDF: $e',
              style: BussnTypography.body14.copyWith(
                color: BussnColors.textOnDark,
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final p = appState.reportFor(widget.periodId);
    final score = appState.diagnosis.score;
    final tier = ScoreTier.fromScore(score);
    final reduced = BussnMotion.isReduced(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau PDF'),
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.bottomRight,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.md,
            BussnSpacing.page,
            BussnSpacing.xxl,
          ),
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: reduced ? 1.0 : 0.0, end: 1.0),
              duration: BussnMotion.oneShot(context, 300),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) {
                return Opacity(
                  opacity: t,
                  child: Transform.scale(
                    scale: 0.96 + (0.04 * t),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.cardAll,
                  border: Border.all(color: BussnColors.hairline),
                  boxShadow: BussnShadows.soft,
                ),
                child: ClipRRect(
                  borderRadius: BussnRadius.cardAll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Garis aksen kop emas di tepi paling atas dokumen
                      Container(
                        height: 6,
                        decoration: const BoxDecoration(
                          gradient: BussnGradients.goldFace,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(BussnSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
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
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Ringkasan Laporan Usaha',
                                        style: BussnTypography.h3_20,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Pemilik: ${appState.auth.name} • Usaha: ${appState.profile.businessName}',
                                        style: BussnTypography.body14.copyWith(
                                          color: BussnColors.textMuted,
                                        ),
                                      ),
                                      Text(
                                        useDemoMode
                                            ? 'Rentang: ${p.dateRange} • ${BussnDummyData4A.pdfGeneratedDate}'
                                            : 'Rentang: ${p.dateRange}',
                                        style: BussnTypography.caption12,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: BussnSpacing.sm),
                                const BussnIllustration(
                                  art: BussnArt.documentPdf,
                                  size: 52,
                                ),
                              ],
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            Container(height: 1.5, color: BussnColors.primary),
                            const SizedBox(height: BussnSpacing.lg),

                            _PdfSectionBlock(
                              title: '1. Laba Rugi Ringkas',
                              rows: p.profitLossLines,
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            _PdfSectionBlock(
                              title: '2. Arus Kas Ringkas',
                              rows: p.cashFlowLines,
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
                                if (p.balanceSheetLines.isNotEmpty)
                                  p.balanceSheetLines.last,
                              ],
                            ),
                            const SizedBox(height: BussnSpacing.md),

                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(BussnSpacing.md),
                              decoration: BoxDecoration(
                                color: BussnColors.bgWarm,
                                borderRadius: BussnRadius.inputAll,
                                border: Border.all(color: BussnColors.hairline),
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
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: BussnSpacing.lg),
                            const DisclaimerBanner(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.lg),

            BussnButton(
              label: useDemoMode ? 'Unduh PDF (Contoh)' : 'Unduh & Bagikan PDF',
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
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: BussnSpacing.xs),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.label,
                    style: BussnTypography.caption12.copyWith(
                      color: r.isTotal
                          ? BussnColors.textPrimary
                          : BussnColors.textMuted,
                      fontWeight: r.isTotal ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: BussnSpacing.sm),
                Text(
                  r.amountText,
                  textAlign: TextAlign.end,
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
      ],
    );
  }
}
