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
import '../widgets/confidence_badge.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/indicator_bar.dart';
import '../widgets/problem_card.dart';
import '../widgets/score_gauge.dart';

/// Layar Diagnosis Kesiapan Usaha terhubung ke DiagnosisRepository (3 skenario tetap) via Riverpod.
/// Menyembunyikan tombol Konsultasi AI ketika Izin Analisis AI dimatikan di Profil.
class DiagnosisScreen extends ConsumerStatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  ConsumerState<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends ConsumerState<DiagnosisScreen> {
  final Set<int> _expandedIndices = <int>{0};
  int _replayKey = 0;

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
    final appState = ref.watch(bussnAppProvider);
    final diag = appState.diagnosis;
    final aiEnabled = appState.preferences.aiConsentEnabled;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text('Diagnosis Usaha'),
        actions: [
          BussnPressable(
            onTap: () => setState(() => _replayKey++),
            semanticLabel: 'Putar ulang animasi skor',
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: BussnSpacing.md),
              child: Center(
                child: Icon(
                  Icons.refresh_rounded,
                  color: BussnColors.textPrimary,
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
            // Kartu Skor Utama + ConfidenceBadge (mengacu 201423.png)
            BussnStaggeredEnter(
              index: 0,
              replayKey: _replayKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: BussnColors.surfaceCard,
                  borderRadius: BussnRadius.cardAll,
                  border: Border.all(color: BussnColors.border),
                  boxShadow: BussnShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final textScale =
                            MediaQuery.textScalerOf(context).scale(1.0);
                        final stackVertical =
                            constraints.maxWidth < 275 || textScale > 1.22;

                        final gauge = ScoreGauge(
                          score: diag.score,
                          size: stackVertical ? 140 : 120,
                          strokeWidth: 11,
                          replayKey: _replayKey,
                        );

                        final details = Column(
                          crossAxisAlignment: stackVertical
                              ? CrossAxisAlignment.center
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Skor Kesiapan Usaha',
                              style: BussnTypography.title16,
                              textAlign: stackVertical
                                  ? TextAlign.center
                                  : TextAlign.start,
                            ),
                            const SizedBox(height: BussnSpacing.xs),
                            Text(
                              diag.scoreSummary,
                              style: BussnTypography.body14.copyWith(
                                color: BussnColors.textMuted,
                              ),
                              textAlign: stackVertical
                                  ? TextAlign.center
                                  : TextAlign.start,
                            ),
                            const SizedBox(height: BussnSpacing.sm),
                            ConfidenceBadge(
                              sample: diag.confidence,
                            ),
                          ],
                        );

                        if (stackVertical) {
                          return Column(
                            children: [
                              gauge,
                              const SizedBox(height: BussnSpacing.md),
                              details,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            gauge,
                            const SizedBox(width: BussnSpacing.md),
                            Expanded(child: details),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BussnSpacing.md),

            // Disclaimer wajib di layar skor
            const DisclaimerBanner(),
            const SizedBox(height: BussnSpacing.lg),

            // Pintasan cepat ke Action Plan & Growth
            Row(
              children: [
                Expanded(
                  child: BussnButton(
                    label: 'Action Plan',
                    leadingIcon: Icons.checklist_rounded,
                    onPressed: () => context.push('/action-plan'),
                  ),
                ),
                const SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: BussnButton(
                    label: 'Growth Plan',
                    variant: BussnButtonVariant.secondaryCream,
                    leadingIcon: Icons.rocket_launch_outlined,
                    onPressed: () => context.push('/growth'),
                  ),
                ),
              ],
            ),
            if (aiEnabled) ...[
              const SizedBox(height: BussnSpacing.sm),
              BussnButton(
                label: 'Tanya Konsultasi AI',
                variant: BussnButtonVariant.secondaryDark,
                leadingIcon: Icons.smart_toy_outlined,
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => context.push('/chat'),
              ),
            ],
            const SizedBox(height: BussnSpacing.xl),

            // 7 Indikator yang bisa dibuka (accordion)
            Text('7 Indikator Kesiapan', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Skenario aktif: ${diag.scenario.label}. Ketuk indikator untuk melihat penjelasan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            for (int i = 0; i < diag.indicators.length; i++) ...[
              _ExpandableIndicatorTile(
                detail: diag.indicators[i],
                expanded: _expandedIndices.contains(i),
                replayKey: _replayKey,
                onToggle: () {
                  setState(() {
                    if (_expandedIndices.contains(i)) {
                      _expandedIndices.remove(i);
                    } else {
                      _expandedIndices.add(i);
                    }
                  });
                },
              ),
              const SizedBox(height: BussnSpacing.sm),
            ],
            const SizedBox(height: BussnSpacing.xl),

            // Kartu Titik Impas (Break-even point)
            Text('Titik Impas Usaha (Contoh)', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Batas minimal penjualan agar seluruh biaya rutin bulanan tertutup.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            OrganicAmberCard(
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
                        child: const Icon(
                          Icons.balance_rounded,
                          size: 20,
                          color: BussnColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.sm),
                      Expanded(
                        child: Text(
                          'Omzet Titik Impas',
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
                      diag.bepRevenueText,
                      style: BussnTypography.tabular(
                        BussnTypography.h2_24.copyWith(
                          color: BussnColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.xs),
                  Text(
                    diag.bepUnitsText,
                    style: BussnTypography.body14Medium.copyWith(
                      color: BussnColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.xs),
                  Text(
                    diag.bepNote,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Kartu Masalah memakai ProblemCard Task 1 -> benar-benar menambah langkah ke Action Plan!
            Text('Masalah Terdeteksi', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Ubah masalah paling penting menjadi langkah di Action Plan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            for (int i = 0; i < diag.problems.length; i++) ...[
              ProblemCard(
                problem: diag.problems[i],
                onConvertToAction: () async {
                  final prob = diag.problems[i];
                  await ref
                      .read(bussnAppProvider.notifier)
                      .addActionFromProblem(prob);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: BussnColors.darkAction,
                        shape: RoundedRectangleBorder(
                          borderRadius: BussnRadius.inputAll,
                        ),
                        content: Text(
                          '"${prob.title}" masuk ke Action Plan.',
                          style: BussnTypography.body14.copyWith(
                            color: BussnColors.textOnDark,
                          ),
                        ),
                      ),
                    );
                  context.push('/action-plan');
                },
              ),
              if (i < diag.problems.length - 1)
                const SizedBox(height: BussnSpacing.md),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BussnBottomNav(
        selectedIndex: 3,
        onSelectTab: (idx) {
          switch (idx) {
            case 0:
              context.go('/beranda');
            case 1:
              context.go('/laporan');
            case 3:
              break;
            case 4:
              context.go('/profil');
          }
        },
        onTapCatat: _openCatatSheet,
      ),
    );
  }
}

class _ExpandableIndicatorTile extends StatelessWidget {
  const _ExpandableIndicatorTile({
    required this.detail,
    required this.expanded,
    required this.replayKey,
    required this.onToggle,
  });

  final IndicatorDetailSample detail;
  final bool expanded;
  final int replayKey;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final duration = BussnMotion.duration(
      context,
      const Duration(milliseconds: 220),
    );

    return BussnPressable(
      onTap: onToggle,
      semanticLabel:
          '${detail.indicator.name}, ${expanded ? "tutup rincian" : "buka rincian"}',
      child: Container(
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.tileAll,
          border: Border.all(
            color: expanded ? BussnColors.primaryPressed : BussnColors.border,
            width: expanded ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            IndicatorBar(
              indicator: detail.indicator,
              replayKey: replayKey,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BussnSpacing.md,
                0,
                BussnSpacing.md,
                BussnSpacing.xs + 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    expanded ? 'Tutup rincian' : 'Lihat rincian',
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textAccentLink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: duration,
                    child: const Icon(
                      Icons.expand_more_rounded,
                      size: 18,
                      color: BussnColors.textAccentLink,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox(width: double.infinity, height: 0),
              secondChild: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                  BussnSpacing.md,
                  0,
                  BussnSpacing.md,
                  BussnSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    const SizedBox(height: BussnSpacing.xs),
                    Text(
                      detail.summary,
                      style: BussnTypography.body14,
                    ),
                    const SizedBox(height: BussnSpacing.xs),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(BussnSpacing.sm + 2),
                      decoration: BoxDecoration(
                        color: BussnColors.surfaceInput,
                        borderRadius: BussnRadius.chipAll,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 16,
                              color: BussnColors.yellowFieldText,
                            ),
                          ),
                          const SizedBox(width: BussnSpacing.xs + 2),
                          Expanded(
                            child: Text(
                              detail.tip,
                              style: BussnTypography.caption12.copyWith(
                                color: BussnColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              crossFadeState: expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: duration,
            ),
          ],
        ),
      ),
    );
  }
}
