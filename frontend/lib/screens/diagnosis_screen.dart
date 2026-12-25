import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_bottom_nav.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/confidence_badge.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/hairline_group.dart';
import '../widgets/indicator_bar.dart';
import '../widgets/problem_card.dart';
import '../widgets/score_gauge.dart';
import '../widgets/trend_chart_preview.dart';

/// Layar Diagnosis Kesiapan Usaha mengacu pada Hasil Readiness Check (201423.png).
/// Tetap memakai ListView (kompatibel test Task 5) dengan ScrollController untuk
/// menyusutkan header intro saat digulir, grid 4 aspek flat, 7 indikator dalam satu
/// HairlineGroup tanpa border ganda, strip titik impas, dan ProblemCard #1 amber.
class DiagnosisScreen extends ConsumerStatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  ConsumerState<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends ConsumerState<DiagnosisScreen> {
  final ScrollController _scrollController = ScrollController();
  final Set<int> _expandedIndices = <int>{0};
  final Map<String, AnomalyFeedback> _anomalyFeedback =
      <String, AnomalyFeedback>{};
  int _replayKey = 0;

  Future<void> _markAnomaly(
    AnomalyAlertSample anomaly,
    AnomalyFeedback feedback,
  ) async {
    BussnMotion.lightHaptic();
    setState(() {
      _anomalyFeedback[anomaly.id] = feedback;
    });
    try {
      await ref
          .read(bussnAppProvider.notifier)
          .markAnomaly(anomaly.id, feedback);
    } catch (_) {
      // Tetap tampilkan status lokal bila belum tersinkron ke server
    }
    if (!mounted) return;
    final label =
        feedback == AnomalyFeedback.wajar ? 'Wajar' : 'Salah catat';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            'Peringatan ${anomaly.ruleId} ditandai "$label".',
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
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
    final appState = ref.watch(bussnAppProvider);
    final diag = appState.diagnosis;
    final aiEnabled = appState.preferences.aiConsentEnabled;

    // 4 ringkasan aspek bergaya 201423.png diambil dari indikator skenario aktif
    final ind = diag.indicators;
    final aspek1 = ind.isNotEmpty ? (ind[0].indicator.score ?? 48) : diag.score;
    final aspek2 = ind.length > 5 ? (ind[5].indicator.score ?? 55) : 60;
    final aspek3 = ind.length > 3 ? (ind[3].indicator.score ?? 50) : 50;
    final aspek4 = ind.length > 4 ? (ind[4].indicator.score ?? 65) : 70;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: AnimatedBuilder(
          animation: _scrollController,
          builder: (context, _) {
            final offset =
                _scrollController.hasClients ? _scrollController.offset : 0.0;
            final scrolled = offset > 40;
            return Row(
              children: [
                const Expanded(
                  child: Text(
                    'Diagnosis Usaha',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (scrolled)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BussnSpacing.sm + 2,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: BussnColors.primary,
                      borderRadius: BussnRadius.pillAll,
                    ),
                    child: Text(
                      'Skor ${diag.score}',
                      style: BussnTypography.tabular(
                        BussnTypography.caption12.copyWith(
                          color: BussnColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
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
        rays: BussnRays.topRight,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.sm,
            BussnSpacing.page,
            118,
          ),
          children: [
            // Sub-header editorial yang memudar halus saat digulir
            AnimatedBuilder(
              animation: _scrollController,
              builder: (context, child) {
                final offset = _scrollController.hasClients
                    ? _scrollController.offset
                    : 0.0;
                final fade = (1.0 - (offset / 72.0)).clamp(0.0, 1.0);
                return Opacity(opacity: fade, child: child);
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: BussnSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hasil Kesiapan Usaha',
                      style: BussnTypography.h2_24,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Skenario aktif: ${diag.scenario.label}',
                      style: BussnTypography.caption12.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Kartu Skor Utama krem lebar berbayangan soft (persis 201423.png)
            BussnStaggeredEnter(
              index: 0,
              replayKey: _replayKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.lg + 2),
                decoration: BoxDecoration(
                  color: BussnColors.surfaceCard,
                  borderRadius: BussnRadius.cardAll,
                  boxShadow: BussnShadows.soft,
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
                          size: stackVertical ? 142 : 124,
                          strokeWidth: 13,
                          replayKey: _replayKey,
                        );

                        final details = Column(
                          crossAxisAlignment: stackVertical
                              ? CrossAxisAlignment.center
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Skor Kesiapan Usaha',
                              style: BussnTypography.title16.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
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
                            ConfidenceBadge(sample: diag.confidence),
                            if (diag.isProvisional) ...[
                              const SizedBox(height: BussnSpacing.xs + 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BussnSpacing.sm + 2,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: BussnColors.yellowFieldBg,
                                  borderRadius: BussnRadius.pillAll,
                                  border: Border.all(
                                    color: BussnColors.yellowFieldBorder,
                                  ),
                                ),
                                child: Text(
                                  'Skor sementara (${diag.scoredIndicatorCount} dari 7 indikator)',
                                  style: BussnTypography.caption12.copyWith(
                                    color: BussnColors.yellowFieldText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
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

            const DisclaimerBanner(),
            const SizedBox(height: BussnSpacing.md),

            // Penjelasan Naratif AI (PRD F-01) dengan fallback "Penjelasan otomatis sederhana"
            _NarrativeExplanationCard(
              narrative: diag.narrative,
              aiEnabled: aiEnabled,
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Ringkasan 4 Aspek 2×2 bergaya persis 201423.png
            Text('Ringkasan Asesmen', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.md),
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.cardAll,
                boxShadow: BussnShadows.soft,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _AspectScoreTile(
                          label: 'Keuangan',
                          score: aspek1,
                          art: BussnArt.aspectKeuangan,
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.md),
                      Expanded(
                        child: _AspectScoreTile(
                          label: 'Administrasi',
                          score: aspek2,
                          art: BussnArt.aspectAdministrasi,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _AspectScoreTile(
                          label: 'Operasional',
                          score: aspek3,
                          art: BussnArt.aspectPemisahan,
                        ),
                      ),
                      const SizedBox(width: BussnSpacing.md),
                      Expanded(
                        child: _AspectScoreTile(
                          label: 'Pertumbuhan',
                          score: aspek4,
                          art: BussnArt.aspectPertumbuhan,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: BussnSpacing.md),

            // Pintasan ke Action Plan (bergaya kartu pastel 201423.png) + Growth Plan + AI
            _DiagnosisActionBanner(
              onTap: () => context.push('/action-plan'),
            ),
            const SizedBox(height: BussnSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final stackBtns =
                    constraints.maxWidth < 300 || textScale > 1.22;
                final growthBtn = BussnButton(
                  label: 'Growth Plan',
                  variant: BussnButtonVariant.secondaryCream,
                  leadingIcon: Icons.rocket_launch_outlined,
                  onPressed: () => context.push('/growth'),
                );
                final aiBtn = BussnButton(
                  label: 'Tanya Konsultasi AI',
                  variant: BussnButtonVariant.secondaryDark,
                  leadingIcon: Icons.smart_toy_outlined,
                  onPressed: () => context.push('/chat'),
                );
                if (!aiEnabled) return growthBtn;
                if (stackBtns) {
                  return Column(
                    children: [
                      growthBtn,
                      const SizedBox(height: BussnSpacing.sm),
                      aiBtn,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: growthBtn),
                    const SizedBox(width: BussnSpacing.sm),
                    Expanded(child: aiBtn),
                  ],
                );
              },
            ),
            const SizedBox(height: BussnSpacing.xl),

            // 7 Indikator dalam SATU HairlineGroup (ZERO kotak ganda konsentris!)
            Text('7 Indikator Kesiapan', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Ketuk indikator untuk membuka penjelasan dan saran praktis.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            HairlineGroup(
              children: [
                for (int i = 0; i < diag.indicators.length; i++)
                  _ExpandableIndicatorRow(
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
              ],
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Grafik Skor Tren Bulanan (PRD E1-04)
            Text('Skor Tren Bulanan', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Skor non-sementara disimpan otomatis tiap akhir bulan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            if (!diag.isProvisional && diag.monthlyScoreTrend.length >= 2)
              TrendChartPreview(
                bars: diag.monthlyScoreTrend,
                replayKey: _replayKey,
                title: 'Tren Skor Bulanan',
                unitLabel: 'Skor 0–100',
                granularityLabel: 'Bulanan',
                maxY: 100,
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.cardAll,
                  border: Border.all(color: BussnColors.hairline),
                ),
                child: Text(
                  'Butuh minimal 2 bulan data skor non-sementara untuk menampilkan grafik tren bulanan.',
                  style: BussnTypography.body14.copyWith(
                    color: BussnColors.textMuted,
                  ),
                ),
              ),
            const SizedBox(height: BussnSpacing.xl),

            // Titik Impas sebagai strip editorial krem-putih (PRD E2-02)
            Text('Titik Impas Usaha (Contoh)', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Batas minimal penjualan agar seluruh biaya rutin bulanan tertutup.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surface,
                borderRadius: BussnRadius.cardAll,
                boxShadow: BussnShadows.soft,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BussnIllustration(art: BussnArt.coin, size: 46),
                      const SizedBox(width: BussnSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Omzet Titik Impas',
                              style: BussnTypography.caption12.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                diag.bepRevenueText,
                                style: BussnTypography.tabular(
                                  BussnTypography.h2_24,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.md),
                  Container(height: 1, color: BussnColors.hairline),
                  const SizedBox(height: BussnSpacing.sm + 2),
                  Text(
                    diag.bepUnitsText,
                    style: BussnTypography.body14Medium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.xs + 2),
                  Wrap(
                    spacing: BussnSpacing.sm,
                    runSpacing: BussnSpacing.xs,
                    children: [
                      _BepMetricPill(
                        label: 'Rata-rata: ${diag.bepDailyAverageText}',
                        warning: false,
                      ),
                      _BepMetricPill(
                        label: 'Rasio aman: ${diag.bepSafetyRatioText}',
                        warning: diag.bepBelowSafe,
                      ),
                    ],
                  ),
                  const SizedBox(height: BussnSpacing.xs + 2),
                  Text(
                    diag.bepNote,
                    style: BussnTypography.caption12,
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            // Deteksi Lonjakan Biaya (A01) & Harga Bahan (A02) — PRD E3-02
            if (diag.anomalies.isNotEmpty) ...[
              Text('Deteksi Lonjakan Biaya & Harga', style: BussnTypography.title16),
              const SizedBox(height: 2),
              Text(
                'Tandai apakah kenaikan harga bahan atau biaya ini wajar atau salah catat.',
                style: BussnTypography.caption12,
              ),
              const SizedBox(height: BussnSpacing.md),
              for (int i = 0; i < diag.anomalies.length; i++) ...[
                _AnomalyAlertCard(
                  anomaly: diag.anomalies[i],
                  feedback: _anomalyFeedback[diag.anomalies[i].id] ??
                      AnomalyFeedback.belumDitandai,
                  onMark: (fb) => _markAnomaly(diag.anomalies[i], fb),
                ),
                if (i < diag.anomalies.length - 1)
                  const SizedBox(height: BussnSpacing.md),
              ],
              const SizedBox(height: BussnSpacing.xl),
            ],

            // Kartu Masalah: hanya #1 pakai OrganicAmberCard, sisanya krem keycap
            Text('Masalah Terdeteksi', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Diurutkan berdasarkan Dampak × Kemudahan (PRD E3-03).',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            if (diag.problems.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.cardAll,
                  border: Border.all(color: BussnColors.hairline),
                ),
                child: Text(
                  'Belum ada masalah terdeteksi',
                  style: BussnTypography.body14Medium,
                ),
              )
            else
              for (int i = 0; i < diag.problems.length; i++) ...[
              ProblemCard(
                problem: diag.problems[i],
                emphasis: i == 0,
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

/// Tile skor 1 aspek mengacu pada 201423.png: latar pastel keycap, art Gaya B,
/// angka 20 sp w800, pil "Baik" hijau #1F7A1D / "Cukup" putih.
class _AspectScoreTile extends StatelessWidget {
  const _AspectScoreTile({
    required this.label,
    required this.score,
    required this.art,
  });

  final String label;
  final int score;
  final BussnArt art;

  @override
  Widget build(BuildContext context) {
    final isStrong = score >= 75;
    final badgeLabel = score >= 70 ? 'Baik' : 'Cukup';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Container(
            padding: const EdgeInsets.all(BussnSpacing.sm + 2),
            decoration: BoxDecoration(
              color: BussnColors.primarySoft,
              borderRadius: BussnRadius.tileAll,
              boxShadow: BussnShadows.keycap(BussnColors.pastelLip),
            ),
            child: Row(
              children: [
                BussnIllustration(art: art, size: 46),
                const SizedBox(width: BussnSpacing.xs + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$score%',
                          style: BussnTypography.tabular(
                            BussnTypography.h3_20.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isStrong
                                ? BussnColors.scoreGreen
                                : BussnColors.surface,
                            borderRadius: BussnRadius.pillAll,
                            border: isStrong
                                ? null
                                : Border.all(
                                    color: BussnColors.textPrimary
                                        .withValues(alpha: 0.3),
                                  ),
                          ),
                          child: Text(
                            badgeLabel,
                            style: BussnTypography.caption12.copyWith(
                              fontSize: 11,
                              color: isStrong
                                  ? BussnColors.textOnDark
                                  : BussnColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: BussnTypography.caption12.copyWith(
            color: BussnColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Kartu CTA Action Plan bergaya bagian bawah 201423.png (mempertahankan teks 'Action Plan').
class _DiagnosisActionBanner extends StatelessWidget {
  const _DiagnosisActionBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Buka Action Plan',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.lg,
            vertical: BussnSpacing.md + 2,
          ),
          decoration: BoxDecoration(
            gradient: BussnGradients.goldFace,
            borderRadius: BussnRadius.tileAll,
            boxShadow: BussnShadows.keycap(BussnColors.primaryLip),
          ),
          child: Row(
            children: [
              const BussnIllustration(art: BussnArt.clipboardCheck, size: 48),
              const SizedBox(width: BussnSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Action Plan',
                      style: BussnTypography.title16.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Dapatkan langkah konkret sesuai kebutuhan bisnismu',
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.textPrimary.withValues(alpha: 0.80),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: BussnColors.textPrimary,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris indikator di dalam HairlineGroup (tanpa border luar ganda!) dengan AnimatedSize.
class _ExpandableIndicatorRow extends StatelessWidget {
  const _ExpandableIndicatorRow({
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
      pressDepth: 1.0,
      semanticLabel:
          '${detail.indicator.name}, ${expanded ? "tutup rincian" : "buka rincian"}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IndicatorBar(
            indicator: detail.indicator,
            replayKey: replayKey,
            embedded: true,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BussnSpacing.lg,
              0,
              BussnSpacing.lg,
              BussnSpacing.sm,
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
          AnimatedSize(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BussnSpacing.lg,
                      0,
                      BussnSpacing.lg,
                      BussnSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(detail.summary, style: BussnTypography.body14),
                        const SizedBox(height: BussnSpacing.sm),
                        // Transparansi rumus bahasa biasa, nilai masukan, & tanggal data (PRD E1-02)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(BussnSpacing.sm + 2),
                          decoration: BoxDecoration(
                            color: BussnColors.surface,
                            borderRadius: BussnRadius.chipAll,
                            border: Border.all(color: BussnColors.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cara hitung: ${detail.formulaPlainText}',
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Nilai masukan: ${detail.inputValuesText}',
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                detail.dataDateText,
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: BussnSpacing.sm),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(BussnSpacing.sm + 2),
                          decoration: BoxDecoration(
                            color: BussnColors.bgWarm,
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
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// Kartu Penjelasan Naratif AI (PRD F-01):
/// menampilkan label "Dijelaskan oleh AI" saat izin AI aktif,
/// atau otomatis beralih ke "Penjelasan otomatis sederhana" saat izin AI dicabut/gagal.
class _NarrativeExplanationCard extends StatelessWidget {
  const _NarrativeExplanationCard({
    required this.narrative,
    required this.aiEnabled,
  });

  final NarrativeExplanationSample narrative;
  final bool aiEnabled;

  @override
  Widget build(BuildContext context) {
    final badgeText =
        aiEnabled ? 'Dijelaskan oleh AI' : 'Penjelasan otomatis sederhana';
    final bodyText = aiEnabled ? narrative.aiText : narrative.fallbackText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surface,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(
          color: aiEnabled ? BussnColors.primary : BussnColors.hairline,
        ),
        boxShadow: BussnShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.sm + 2,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: aiEnabled ? BussnColors.primarySoft : BussnColors.bgWarm,
              borderRadius: BussnRadius.pillAll,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  aiEnabled
                      ? Icons.auto_awesome_rounded
                      : Icons.description_outlined,
                  size: 14,
                  color: BussnColors.textPrimary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    badgeText,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: BussnSpacing.sm + 2),
          Text(
            bodyText,
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BepMetricPill extends StatelessWidget {
  const _BepMetricPill({
    required this.label,
    required this.warning,
  });

  final String label;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.sm + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: warning ? BussnColors.scoreRedBg : BussnColors.bgWarm,
        borderRadius: BussnRadius.pillAll,
        border: Border.all(
          color: warning ? BussnColors.scoreRed : BussnColors.hairline,
        ),
      ),
      child: Text(
        label,
        style: BussnTypography.tabular(
          BussnTypography.caption12.copyWith(
            color: warning ? BussnColors.scoreRedText : BussnColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Kartu Deteksi Lonjakan Biaya (A01) & Kenaikan Harga Bahan (A02) — PRD E3-02.
class _AnomalyAlertCard extends StatelessWidget {
  const _AnomalyAlertCard({
    required this.anomaly,
    required this.feedback,
    required this.onMark,
  });

  final AnomalyAlertSample anomaly;
  final AnomalyFeedback feedback;
  final ValueChanged<AnomalyFeedback> onMark;

  @override
  Widget build(BuildContext context) {
    final isHigh = anomaly.severity == ProblemSeverity.tinggi;
    final statusBadge = switch (feedback) {
      AnomalyFeedback.belumDitandai => null,
      AnomalyFeedback.wajar => 'Ditandai: Wajar',
      AnomalyFeedback.salahCatat => 'Ditandai: Salah catat',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surface,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(
          color: isHigh ? BussnColors.scoreRed : BussnColors.yellowFieldBorder,
        ),
        boxShadow: BussnShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm + 2,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: isHigh
                      ? BussnColors.scoreRedBg
                      : BussnColors.yellowFieldBg,
                  borderRadius: BussnRadius.pillAll,
                ),
                child: Text(
                  '${anomaly.ruleId} • ${isHigh ? "Tinggi" : "Sedang"}',
                  style: BussnTypography.caption12.copyWith(
                    color: isHigh
                        ? BussnColors.scoreRedText
                        : BussnColors.yellowFieldText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: BussnColors.bgWarm,
                  borderRadius: BussnRadius.pillAll,
                ),
                child: Text(
                  anomaly.detectedDateText,
                  style: BussnTypography.caption12,
                ),
              ),
              if (statusBadge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: BussnColors.primarySoft,
                    borderRadius: BussnRadius.pillAll,
                  ),
                  child: Text(
                    statusBadge,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: BussnSpacing.sm),
          Text(anomaly.title, style: BussnTypography.title16),
          const SizedBox(height: 4),
          Text(
            'Sumber: ${anomaly.merchantOrCategory}',
            style: BussnTypography.caption12.copyWith(
              color: BussnColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: BussnSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(BussnSpacing.sm + 2),
            decoration: BoxDecoration(
              color: BussnColors.bgWarm,
              borderRadius: BussnRadius.inputAll,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  anomaly.oldValueText,
                  style: BussnTypography.tabular(BussnTypography.caption12),
                ),
                const SizedBox(height: 2),
                Text(
                  anomaly.newValueText,
                  style: BussnTypography.tabular(
                    BussnTypography.body14Medium.copyWith(
                      color: BussnColors.scoreRedText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: BussnSpacing.md),
          Wrap(
            spacing: BussnSpacing.sm,
            runSpacing: BussnSpacing.xs,
            children: [
              _AnomalyActionPill(
                label: 'Wajar',
                selected: feedback == AnomalyFeedback.wajar,
                onTap: () => onMark(AnomalyFeedback.wajar),
              ),
              _AnomalyActionPill(
                label: 'Salah catat',
                selected: feedback == AnomalyFeedback.salahCatat,
                onTap: () => onMark(AnomalyFeedback.salahCatat),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnomalyActionPill extends StatelessWidget {
  const _AnomalyActionPill({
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
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.md,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: selected ? BussnColors.darkAction : BussnColors.surface,
            borderRadius: BussnRadius.pillAll,
            border: Border.all(
              color: selected ? BussnColors.darkAction : BussnColors.border,
            ),
          ),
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
    );
  }
}
