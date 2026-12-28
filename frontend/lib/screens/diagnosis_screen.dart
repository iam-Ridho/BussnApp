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
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/confidence_badge.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/hairline_group.dart';
import '../widgets/indicator_bar.dart';
import '../widgets/problem_card.dart';
import '../widgets/score_gauge.dart';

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
  int _replayKey = 0;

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

    // 4 ringkasan aspek bergaya 201423.png diambil dari indikator aktif
    final ind = diag.indicators;
    int? findScore(List<String> keywords, int fallbackIdx) {
      for (final item in ind) {
        final lower = item.indicator.name.toLowerCase();
        if (keywords.any(lower.contains)) {
          return item.indicator.score;
        }
      }
      return fallbackIdx < ind.length ? ind[fallbackIdx].indicator.score : null;
    }

    final int? aspek1 = useDemoMode
        ? (ind.isNotEmpty ? (ind[0].indicator.score ?? 48) : diag.score)
        : findScore(['profitabilitas', 'keuangan'], 0);
    final int? aspek2 = useDemoMode
        ? (ind.length > 5 ? (ind[5].indicator.score ?? 55) : 60)
        : findScore(['administrasi'], 6);
    final int? aspek3 = useDemoMode
        ? (ind.length > 3 ? (ind[3].indicator.score ?? 50) : 50)
        : findScore(['efisiensi', 'disiplin', 'operasional'], 3);
    final int? aspek4 = useDemoMode
        ? (ind.length > 4 ? (ind[4].indicator.score ?? 65) : 70)
        : findScore(['pertumbuhan'], 2);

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
                      useDemoMode
                          ? 'Skenario aktif: ${diag.scenario.label}'
                          : 'Ringkasan kesehatan & kesiapan usahamu saat ini',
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

            if (appState.narrative != null) ...[
              const SizedBox(height: BussnSpacing.lg),
              Container(
                width: double.infinity,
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
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 18,
                          color: BussnColors.primaryPressed,
                        ),
                        const SizedBox(width: BussnSpacing.xs),
                        Expanded(
                          child: Text(
                            'Ringkasan Kondisi Usaha',
                            style: BussnTypography.title16,
                          ),
                        ),
                        if (appState.narrative!.label != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BussnSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: BussnColors.primarySoft,
                              borderRadius: BussnRadius.pillAll,
                            ),
                            child: Text(
                              appState.narrative!.label!,
                              style: BussnTypography.caption12.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.sm),
                    Text(
                      appState.narrative!.narrative,
                      style: BussnTypography.body14,
                    ),
                    if (appState.narrative!.highlights.isNotEmpty) ...[
                      const SizedBox(height: BussnSpacing.sm),
                      for (final h in appState.narrative!.highlights)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '• $h',
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                    if (appState.narrative!.caveat.isNotEmpty) ...[
                      const SizedBox(height: BussnSpacing.xs),
                      Text(
                        appState.narrative!.caveat,
                        style: BussnTypography.caption12,
                      ),
                    ],
                  ],
                ),
              ),
            ],

            if (appState.scoreHistory.isNotEmpty) ...[
              const SizedBox(height: BussnSpacing.xl),
              Text('Tren Skor Bulanan', style: BussnTypography.title16),
              const SizedBox(height: 2),
              Text(
                'Perkembangan skor kesiapan dari bulan ke bulan.',
                style: BussnTypography.caption12,
              ),
              const SizedBox(height: BussnSpacing.md),
              HairlineGroup(
                children: [
                  for (final pt in appState.scoreHistory)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BussnSpacing.lg,
                        vertical: BussnSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pt.isLive
                                      ? '${pt.monthLabel} (Bulan ini)'
                                      : pt.monthLabel,
                                  style: BussnTypography.body14Medium,
                                ),
                                Text(
                                  '${pt.category} • Keyakinan ${pt.confidenceLevel}',
                                  style: BussnTypography.caption12,
                                ),
                              ],
                            ),
                          ),
                          if (pt.deltaPrev != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: BussnSpacing.sm,
                              ),
                              child: Text(
                                pt.deltaPrev! >= 0
                                    ? '+${pt.deltaPrev}'
                                    : '${pt.deltaPrev}',
                                style: BussnTypography.tabular(
                                  BussnTypography.caption12.copyWith(
                                    color: pt.deltaPrev! >= 0
                                        ? BussnColors.scoreGreenText
                                        : BussnColors.scoreRedText,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          Text(
                            '${pt.score}/100',
                            style: BussnTypography.tabular(
                              BussnTypography.title16,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],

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

            // Titik Impas sebagai strip editorial krem-putih (menyisakan amber untuk Masalah #1)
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
                  const SizedBox(height: 2),
                  Text(
                    diag.bepNote,
                    style: BussnTypography.caption12,
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.xl),

            if (appState.anomalies.isNotEmpty) ...[
              Text('Anomali Terdeteksi', style: BussnTypography.title16),
              const SizedBox(height: 2),
              Text(
                'Lonjakan biaya atau perubahan harga bahan yang perlu dicek.',
                style: BussnTypography.caption12,
              ),
              const SizedBox(height: BussnSpacing.md),
              HairlineGroup(
                children: [
                  for (final anom in appState.anomalies)
                    Padding(
                      padding: const EdgeInsets.all(BussnSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BussnSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: anom.severity.toLowerCase() == 'tinggi'
                                      ? BussnColors.scoreRedBg
                                      : BussnColors.scoreOrangeBg,
                                  borderRadius: BussnRadius.pillAll,
                                ),
                                child: Text(
                                  '${anom.code} • ${anom.severity}',
                                  style: BussnTypography.caption12.copyWith(
                                    color: anom.severity.toLowerCase() == 'tinggi'
                                        ? BussnColors.scoreRedText
                                        : BussnColors.scoreOrangeText,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Text(anom.summary, style: BussnTypography.body14),
                          const SizedBox(height: BussnSpacing.sm),
                          Wrap(
                            spacing: BussnSpacing.sm,
                            children: [
                              BussnChip(
                                label: 'Wajar',
                                onTap: () => ref
                                    .read(bussnAppProvider.notifier)
                                    .patchAnomaly(anom.id, 'wajar'),
                              ),
                              BussnChip(
                                label: 'Salah catat',
                                onTap: () => ref
                                    .read(bussnAppProvider.notifier)
                                    .patchAnomaly(anom.id, 'salah_catat'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: BussnSpacing.xl),
            ],

            // Kartu Masalah: hanya #1 pakai OrganicAmberCard, sisanya krem keycap
            Text('Masalah Terdeteksi', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Ubah masalah paling penting menjadi langkah di Action Plan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            for (int i = 0; i < diag.problems.length; i++) ...[
              ProblemCard(
                problem: diag.problems[i],
                emphasis: i == 0,
                onSnooze: diag.problems[i].id != null
                    ? () async {
                        final prob = diag.problems[i];
                        await ref
                            .read(bussnAppProvider.notifier)
                            .snoozeProblem(prob.id!);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: BussnColors.darkAction,
                              content: Text(
                                '"${prob.title}" diabaikan selama 30 hari.',
                                style: BussnTypography.body14.copyWith(
                                  color: BussnColors.textOnDark,
                                ),
                              ),
                            ),
                          );
                      }
                    : null,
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
  final int? score;
  final BussnArt art;

  @override
  Widget build(BuildContext context) {
    final val = score;
    final isStrong = val != null && val >= 75;
    final badgeLabel = val == null
        ? 'Belum'
        : (val >= 70 ? 'Baik' : 'Cukup');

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
                          val != null ? '$val%' : '—',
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
