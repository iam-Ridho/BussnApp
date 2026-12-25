import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import '../core/pdf/bank_ready_pdf_builder.dart';
import '../data/dummy.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/disclaimer_banner.dart';

typedef PdfShareCallback = Future<bool> Function(
  Uint8List bytes,
  String fileName,
);

/// Layar Pratinjau PDF Laporan Usaha (PRD D-05):
/// kertas putih berbayangan lembut, kop dokumen garis emas + logo + art PDF,
/// menampilkan asumsi HPP, tingkat keyakinan, label "Data belum cukup (n hari)"
/// bila data < 30 hari, disclaimer wajib, serta ekspor & bagikan PDF asli.
class ReportPdfPreviewScreen extends ConsumerStatefulWidget {
  const ReportPdfPreviewScreen({
    super.key,
    this.periodId = 'des2026',
    this.onSharePdf,
  });

  final String periodId;
  final PdfShareCallback? onSharePdf;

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

      bool sharedViaSheet = false;
      try {
        if (widget.onSharePdf != null) {
          sharedViaSheet =
              await widget.onSharePdf!(outcome.pdfBytes, outcome.fileName);
        } else {
          sharedViaSheet = await Printing.sharePdf(
            bytes: outcome.pdfBytes,
            filename: outcome.fileName,
          );
        }
      } on MissingPluginException {
        sharedViaSheet = false;
      }

      if (!mounted) return;
      final sizeKb = (outcome.sizeBytes / 1024).toStringAsFixed(1);
      final statusMsg = sharedViaSheet
          ? 'PDF siap-bank dibagikan: ${outcome.fileName} ($sizeKb KB).'
          : 'PDF siap-bank dibuat: ${outcome.fileName} ($sizeKb KB • ${outcome.periodLabel}).';

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BussnColors.darkAction,
            shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
            content: Text(
              statusMsg,
              style: BussnTypography.body14.copyWith(
                color: BussnColors.textOnDark,
              ),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BussnColors.scoreRedText,
            shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
            content: Text(
              'Gagal menyiapkan PDF. Silakan coba lagi.',
              style: BussnTypography.body14.copyWith(
                color: BussnColors.textOnDark,
              ),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (p, diag, ownerName, businessName) = ref.watch(
      bussnAppProvider.select(
        (s) => (
          s.reportFor(widget.periodId),
          s.diagnosis,
          s.auth.name,
          s.profile.businessName,
        ),
      ),
    );
    final score = diag.score;
    final tier = ScoreTier.fromScore(score);
    final reduced = BussnMotion.isReduced(context);
    final printedDate = BankReadyPdfBuilder.formatDateId(DateTime.now());
    final isDataInsufficient = diag.dataDays < 30;
    final insufficientLabel = 'Data belum cukup (${diag.dataDays} hari)';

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
                                        'Pemilik: $ownerName • Usaha: $businessName',
                                        style: BussnTypography.body14.copyWith(
                                          color: BussnColors.textMuted,
                                        ),
                                      ),
                                      Text(
                                        'Rentang: ${p.dateRange} • Dicetak $printedDate',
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

                            if (isDataInsufficient) ...[
                              const SizedBox(height: BussnSpacing.md),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BussnSpacing.md,
                                  vertical: BussnSpacing.sm + 2,
                                ),
                                decoration: BoxDecoration(
                                  color: BussnColors.yellowFieldBg,
                                  borderRadius: BussnRadius.inputAll,
                                  border: Border.all(
                                    color: BussnColors.yellowFieldBorder,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 1),
                                      child: Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                        color: BussnColors.yellowFieldText,
                                      ),
                                    ),
                                    const SizedBox(width: BussnSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        '$insufficientLabel — PDF tetap dapat dibuat sebagai gambaran awal.',
                                        style:
                                            BussnTypography.caption12.copyWith(
                                          color: BussnColors.yellowFieldText,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: BussnSpacing.lg),

                            _PdfSectionBlock(
                              title: '1. Laba Rugi Ringkas',
                              rows: [
                                p.profitLossLines.first,
                                p.profitLossLines[1],
                                p.profitLossLines.last,
                              ],
                              footnote: 'Asumsi HPP: ${p.hppMethodLabel}',
                            ),
                            const SizedBox(height: BussnSpacing.md),
                            _PdfSectionBlock(
                              title: '2. Arus Kas Ringkas',
                              rows: [
                                p.cashFlowLines.first,
                                p.cashFlowLines.last,
                              ],
                              footnote: p.netCashDelta,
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
                                color: BussnColors.bgWarm,
                                borderRadius: BussnRadius.inputAll,
                                border: Border.all(color: BussnColors.hairline),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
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
                                              BussnTypography.caption12
                                                  .copyWith(
                                                color: tier.textColor,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: BussnSpacing.xs + 2),
                                  Text(
                                    'Keyakinan: ${diag.confidence.shortReason}',
                                    style: BussnTypography.caption12.copyWith(
                                      color: BussnColors.textMuted,
                                      fontWeight: FontWeight.w600,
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
              label: 'Unduh & Bagikan PDF',
              loadingLabel: 'Menyiapkan dokumen PDF...',
              isLoading: _exporting,
              leadingIcon: Icons.share_rounded,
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
    this.footnote,
  });

  final String title;
  final List<ReportLineSample> rows;
  final String? footnote;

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
        if (footnote != null) ...[
          const SizedBox(height: 2),
          Text(
            footnote!,
            style: BussnTypography.caption12.copyWith(
              color: BussnColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}
