import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../data/remote/api_client.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/bussn_illustration.dart';
import '../widgets/demo_mode_bar.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/hairline_group.dart';

/// Layar Growth Plan (tetap ListView): keadaan terkunci dengan art padlock + syarat
/// dalam HairlineGroup, tile tujuan ber-art target/chartUp, bar rentang modal min–maks,
/// dan peta 3 tahap sebagai stepper vertikal (simpul emas + garis putus-putus).
class GrowthScreen extends ConsumerStatefulWidget {
  const GrowthScreen({super.key});

  @override
  ConsumerState<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends ConsumerState<GrowthScreen> {
  bool? _manualUnlockedOverride;
  late String _selectedGoalId;
  late String _selectedCapital;
  GrowthProjectionData? _projection;
  bool _savingPlan = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(bussnAppProvider).growthPlan;
    _selectedGoalId = saved.goalId;
    _selectedCapital = saved.capitalRange;
    if (!useDemoMode) {
      Future.microtask(_loadProjection);
    }
  }

  Future<void> _loadProjection() async {
    if (useDemoMode) return;
    final proj = await ref.read(bussnAppProvider.notifier).projectGrowth(
          goalId: _selectedGoalId,
          capitalRange: _selectedCapital,
        );
    if (!mounted) return;
    setState(() => _projection = proj);
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final unlocked =
        _manualUnlockedOverride ?? appState.diagnosis.growthUnlocked;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Growth Plan'),
      ),
      body: BussnWarmCanvas(
        rays: BussnRays.bottomRight,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.sm,
            BussnSpacing.page,
            BussnSpacing.xxl,
          ),
          children: [
            if (useDemoMode) ...[
              DemoModeBar(
                label: 'Pratinjau',
                options: const ['Terkunci', 'Terbuka'],
                selectedIndex: unlocked ? 1 : 0,
                onSelect: (idx) =>
                    setState(() => _manualUnlockedOverride = idx == 1),
              ),
              const SizedBox(height: BussnSpacing.lg),
            ],

            if (!unlocked)
              ..._buildLockedView(appState.diagnosis)
            else
              ..._buildUnlockedView(appState.growthPlan),

            const SizedBox(height: BussnSpacing.lg),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildLockedView(DiagnosisScenarioSnapshot diag) {
    final scoreOk = diag.score >= 60;
    return [
      BussnStaggeredEnter(
        index: 0,
        child: Container(
          padding: const EdgeInsets.all(BussnSpacing.xl),
          decoration: BoxDecoration(
            color: BussnColors.surfaceCard,
            borderRadius: BussnRadius.cardAll,
            boxShadow: BussnShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const BussnIllustration(
                art: BussnArt.padlock,
                size: 92,
                contactShadow: true,
              ),
              const SizedBox(height: BussnSpacing.md),
              Text(
                'Growth Plan masih terkunci',
                style: BussnTypography.h3_20,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BussnSpacing.sm),
              Text(
                diag.growthUnlockReason.isNotEmpty
                    ? diag.growthUnlockReason
                    : 'Lengkapi fondasi catatan usahamu terlebih dahulu agar rencana pertumbuhan 3 tahap benar-benar sesuai kondisimu.',
                style: BussnTypography.body14.copyWith(
                  color: BussnColors.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BussnSpacing.lg),
              HairlineGroup(
                showShadow: false,
                showBorder: true,
                children: [
                  _UnlockRequirementRow(
                    done: scoreOk,
                    text: 'Skor Kesiapan minimal 60 (saat ini ${diag.score})',
                  ),
                  _UnlockRequirementRow(
                    done: diag.growthUnlocked,
                    text: diag.scenario == DemoScenario.hariPertama
                        ? 'Minimal 30 hari data catatan (saat ini 1/30 hari)'
                        : 'Minimal 30 hari data catatan (saat ini 28/30 hari)',
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.lg),
              BussnButton(
                label: 'Lihat Pratinjau Terbuka',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => setState(() => _manualUnlockedOverride = true),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: BussnSpacing.md),
      BussnButton(
        label: 'Lengkapi Action Plan',
        variant: BussnButtonVariant.secondaryCream,
        leadingIcon: Icons.checklist_rounded,
        onPressed: () => context.push('/action-plan'),
      ),
    ];
  }

  List<Widget> _buildUnlockedView(GrowthPlanData savedPlan) {
    final goals = BussnDummyData4B.growthGoals;
    final ranges = BussnDummyData4B.growthCapitalRanges;
    final selectedGoal = goals.firstWhere(
      (g) => g.id == _selectedGoalId,
      orElse: () => goals.first,
    );
    final rangeIdx = ranges.indexOf(_selectedCapital).clamp(0, ranges.length - 1);
    final rangeFraction = (rangeIdx + 1) / ranges.length;

    return [
      // 1. Pilih tujuan pertumbuhan dengan art target / chartUp
      BussnStaggeredEnter(
        index: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Pilih tujuan pertumbuhan', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Rencana 3 tahap akan disesuaikan dengan pilihanmu.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              children: [
                for (final g in goals)
                  BussnChip(
                    label: g.label,
                    icon: g.icon,
                    selected: _selectedGoalId == g.id,
                    onTap: () {
                      setState(() => _selectedGoalId = g.id);
                      _loadProjection();
                    },
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surface,
                borderRadius: BussnRadius.cardAll,
                boxShadow: BussnShadows.soft,
              ),
              child: Row(
                children: [
                  BussnIllustration(
                    art: goals.indexOf(selectedGoal).isEven
                        ? BussnArt.target
                        : BussnArt.chartUp,
                    size: 54,
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedGoal.label,
                          style: BussnTypography.body14Medium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selectedGoal.description,
                          style: BussnTypography.body14.copyWith(
                            color: BussnColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.xl),

      // 2. Rentang modal dengan visual bar min–maks
      BussnStaggeredEnter(
        index: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('2. Perkiraan rentang modal', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Hanya sebagai pemandu persiapan, bukan pengajuan pembiayaan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              children: [
                for (final range in ranges)
                  BussnChip(
                    label: range,
                    selected: _selectedCapital == range,
                    onTap: () {
                      setState(() => _selectedCapital = range);
                      _loadProjection();
                    },
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.tileAll,
                boxShadow: BussnShadows.soft,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: BussnSpacing.sm,
                      runSpacing: 2,
                      children: [
                        Text(
                          ranges.first,
                          style: BussnTypography.tabular(
                            BussnTypography.caption12,
                          ),
                        ),
                        Text(
                          _selectedCapital,
                          style: BussnTypography.tabular(
                            BussnTypography.body14Medium.copyWith(
                              fontWeight: FontWeight.w800,
                              color: BussnColors.textAccentLink,
                            ),
                          ),
                        ),
                        Text(
                          ranges.last,
                          style: BussnTypography.tabular(
                            BussnTypography.caption12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  ClipRRect(
                    borderRadius: BussnRadius.pillAll,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: rangeFraction),
                      duration: BussnMotion.duration(
                        context,
                        const Duration(milliseconds: 280),
                      ),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) {
                        return Container(
                          height: 10,
                          width: double.infinity,
                          color: BussnColors.surfaceNav,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: v.clamp(0.08, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: BussnGradients.goldFace,
                                borderRadius: BussnRadius.pillAll,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (!useDemoMode && _projection != null) ...[
        const SizedBox(height: BussnSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(BussnSpacing.lg),
          decoration: BoxDecoration(
            color: BussnColors.surface,
            borderRadius: BussnRadius.cardAll,
            border: Border.all(color: BussnColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Proyeksi Modal Server', style: BussnTypography.body14Medium),
              const SizedBox(height: BussnSpacing.xs),
              Text(
                'Total kebutuhan: ${_projection!.kebutuhanDisplay}',
                style: BussnTypography.tabular(BussnTypography.title16),
              ),
              const SizedBox(height: 2),
              Text(
                'Modal kerja: ${_projection!.modalKerjaDisplay}',
                style: BussnTypography.caption12,
              ),
              Text(
                'Perkiraan balik modal: ${_projection!.paybackDisplay}',
                style: BussnTypography.caption12,
              ),
              for (final w in _projection!.warnings) ...[
                const SizedBox(height: 4),
                Text(
                  '• $w',
                  style: BussnTypography.caption12.copyWith(
                    color: BussnColors.scoreOrangeText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],

      const SizedBox(height: BussnSpacing.xl),

      // 3. Peta 3 tahap sebagai stepper vertikal (simpul emas + garis putus-putus)
      Text(
        '3. Peta 3 Tahap (${selectedGoal.label} • $_selectedCapital)',
        style: BussnTypography.title16,
      ),
      if (savedPlan.ringkasan != null && savedPlan.ringkasan!.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(savedPlan.ringkasan!, style: BussnTypography.body14),
      ],
      const SizedBox(height: BussnSpacing.md),
      if (!useDemoMode && savedPlan.stages.isNotEmpty)
        for (int i = 0; i < savedPlan.stages.length; i++)
          BussnStaggeredEnter(
            index: 2 + i,
            child: _GrowthMilestoneStep(
              stage: GrowthStageSample(
                stageNumber: savedPlan.stages[i].tahap,
                title: savedPlan.stages[i].tujuan,
                duration: 'Minggu ${savedPlan.stages[i].minggu}',
                summary: [
                  ...savedPlan.stages[i].aktivitas,
                  if (savedPlan.stages[i].indikatorKeberhasilan.isNotEmpty)
                    'Target: ${savedPlan.stages[i].indikatorKeberhasilan}',
                ].join(' • '),
              ),
              isLast: i == savedPlan.stages.length - 1,
            ),
          )
      else
        for (int i = 0; i < BussnDummyData4B.growthStages.length; i++)
          BussnStaggeredEnter(
            index: 2 + i,
            child: _GrowthMilestoneStep(
              stage: BussnDummyData4B.growthStages[i],
              isLast: i == BussnDummyData4B.growthStages.length - 1,
            ),
          ),

      if (savedPlan.savedAtText != null) ...[
        const SizedBox(height: BussnSpacing.sm),
        Text(
          useDemoMode
              ? 'Tersimpan lokal: ${savedPlan.savedAtText}'
              : 'Tersimpan di server: ${savedPlan.savedAtText}',
          style: BussnTypography.caption12.copyWith(
            color: BussnColors.scoreGreenText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
      const SizedBox(height: BussnSpacing.md),
      BussnButton(
        label: useDemoMode ? 'Simpan Rencana' : 'Simpan & Susun Rencana',
        isLoading: _savingPlan,
        leadingIcon: Icons.bookmark_added_outlined,
        onPressed: _savingPlan
            ? null
            : () async {
                setState(() => _savingPlan = true);
                try {
                  await ref.read(bussnAppProvider.notifier).saveGrowthPlan(
                        GrowthPlanData(
                          goalId: _selectedGoalId,
                          capitalRange: _selectedCapital,
                          savedAtText:
                              '${selectedGoal.label} • $_selectedCapital',
                        ),
                      );
                  if (!mounted) return;
                  setState(() => _savingPlan = false);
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
                          useDemoMode
                              ? 'Rencana "${selectedGoal.label}" ($_selectedCapital) tersimpan lokal.'
                              : 'Rencana "${selectedGoal.label}" ($_selectedCapital) tersimpan di server.',
                          style: BussnTypography.body14.copyWith(
                            color: BussnColors.textOnDark,
                          ),
                        ),
                      ),
                    );
                } on ApiException catch (e) {
                  if (!mounted) return;
                  setState(() => _savingPlan = false);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: BussnColors.darkAction,
                        content: Text(
                          e.message,
                          style: BussnTypography.body14.copyWith(
                            color: BussnColors.textOnDark,
                          ),
                        ),
                      ),
                    );
                }
              },
      ),
    ];
  }
}

class _UnlockRequirementRow extends StatelessWidget {
  const _UnlockRequirementRow({
    required this.done,
    required this.text,
  });

  final bool done;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.sm + 3,
      ),
      child: Row(
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: done ? BussnColors.scoreGreenText : BussnColors.textMuted,
          ),
          const SizedBox(width: BussnSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: BussnTypography.caption12.copyWith(
                color: BussnColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stepper vertikal 3 tahap: simpul emas bulat + garis putus-putus penghubung.
class _GrowthMilestoneStep extends StatelessWidget {
  const _GrowthMilestoneStep({
    required this.stage,
    required this.isLast,
  });

  final GrowthStageSample stage;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: BussnGradients.goldFace,
                    shape: BoxShape.circle,
                    boxShadow: BussnShadows.keycap(
                      BussnColors.primaryLip,
                      pressed: true,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${stage.stageNumber}',
                      style: BussnTypography.tabular(
                        BussnTypography.title16.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: CustomPaint(
                        size: const Size(2, double.infinity),
                        painter: const _VerticalDashedLinePainter(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: BussnSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : BussnSpacing.md),
              child: Container(
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.cardAll,
                  boxShadow: BussnShadows.soft,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: BussnSpacing.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(stage.title, style: BussnTypography.title16),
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
                            stage.duration,
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: BussnSpacing.xs),
                    Text(
                      stage.summary,
                      style: BussnTypography.body14.copyWith(
                        color: BussnColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDashedLinePainter extends CustomPainter {
  const _VerticalDashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BussnColors.primaryPressed.withValues(alpha: 0.65)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + 6).clamp(0, size.height)),
        paint,
      );
      y += 11;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
