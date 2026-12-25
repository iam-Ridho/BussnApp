import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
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
  late int _minInvestRp;
  late int _maxInvestRp;
  late int _workingCapitalMonths;
  CapitalProjectionResult? _projection;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(bussnAppProvider).growthPlan;
    _selectedGoalId = saved.goalId;
    _selectedCapital = saved.capitalRange;
    _minInvestRp = saved.minInvestRp;
    _maxInvestRp = saved.maxInvestRp;
    _workingCapitalMonths = saved.workingCapitalMonths;
    Future<void>.microtask(_refreshProjection);
  }

  Future<void> _refreshProjection() async {
    final diag = ref.read(bussnAppProvider).diagnosis;
    final res = await ref.read(bussnAppProvider.notifier).previewCapitalProjection(
          goalId: _selectedGoalId,
          minInvestRp: _minInvestRp,
          maxInvestRp: _maxInvestRp,
          workingCapitalMonths: _workingCapitalMonths,
          isMarginThinOrDeclining: diag.bepBelowSafe,
        );
    if (!mounted) return;
    setState(() => _projection = res);
  }

  void _applyPresetRange(String rangeLabel) {
    final (int minVal, int maxVal) = switch (rangeLabel) {
      'Rp5–10 jt' => (5000000, 10000000),
      'Rp10–20 jt' => (10000000, 20000000),
      'Rp20–40 jt' => (20000000, 40000000),
      _ => (40000000, 60000000),
    };
    setState(() {
      _selectedCapital = rangeLabel;
      _minInvestRp = minVal;
      _maxInvestRp = maxVal;
    });
    _refreshProjection();
  }

  void _adjustMinInvest(int delta) {
    final nextMin = (_minInvestRp + delta).clamp(2500000, 100000000);
    final nextMax = _maxInvestRp < nextMin ? nextMin : _maxInvestRp;
    setState(() {
      _minInvestRp = nextMin;
      _maxInvestRp = nextMax;
    });
    _refreshProjection();
  }

  void _adjustMaxInvest(int delta) {
    final nextMax = (_maxInvestRp + delta).clamp(_minInvestRp, 150000000);
    setState(() => _maxInvestRp = nextMax);
    _refreshProjection();
  }

  void _setWorkingCapitalMonths(int months) {
    if (_workingCapitalMonths == months) return;
    setState(() => _workingCapitalMonths = months);
    _refreshProjection();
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
            DemoModeBar(
              label: 'Pratinjau',
              options: const ['Terkunci', 'Terbuka'],
              selectedIndex: unlocked ? 1 : 0,
              onSelect: (idx) =>
                  setState(() => _manualUnlockedOverride = idx == 1),
            ),
            const SizedBox(height: BussnSpacing.lg),

            if (!unlocked)
              ..._buildLockedView(appState.diagnosis)
            else
              ..._buildUnlockedView(appState.diagnosis, appState.growthPlan),

            const SizedBox(height: BussnSpacing.lg),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildLockedView(DiagnosisScenarioSnapshot diag) {
    final scoreOk = diag.score >= 75;
    final confidenceHigh =
        diag.confidence.level == ConfidenceLevel.tinggi && diag.dataDays >= 30;
    final noCriticalGateProblem = !diag.problems.any(
      (p) =>
          p.severity == ProblemSeverity.tinggi &&
          (p.ruleCode == 'R05' || p.ruleCode == 'R06' || p.ruleCode == 'R07'),
    );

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
                    : 'Lengkapi fondasi catatan usahamu terlebih dahulu agar rencana pertumbuhan 12 minggu benar-benar sesuai kondisimu.',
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
                    text: 'Skor Kesiapan minimal 75 (saat ini ${diag.score})',
                  ),
                  _UnlockRequirementRow(
                    done: confidenceHigh,
                    text:
                        'Keyakinan Tinggi & minimal 30 hari data (saat ini ${diag.dataDays}/30 hari)',
                  ),
                  _UnlockRequirementRow(
                    done: noCriticalGateProblem,
                    text:
                        'Bebas masalah Tinggi R05 (Kas pendek), R06 (Titik impas), & R07 (Cicilan)',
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

  List<Widget> _buildUnlockedView(
    DiagnosisScenarioSnapshot diag,
    GrowthPlanData savedPlan,
  ) {
    final goals = BussnDummyData4B.growthGoals;
    final ranges = BussnDummyData4B.growthCapitalRanges;
    final selectedGoal = goals.firstWhere(
      (g) => g.id == _selectedGoalId,
      orElse: () => goals.first,
    );
    final rangeIdx = ranges.indexOf(_selectedCapital).clamp(0, ranges.length - 1);
    final rangeFraction = (rangeIdx + 1) / ranges.length;
    final proj = _projection;

    return [
      // Banner wajib PRD F-04 bila gerbang kesiapan belum terpenuhi
      if (!diag.growthUnlocked) ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(BussnSpacing.md),
          decoration: BoxDecoration(
            color: BussnColors.yellowFieldBg,
            borderRadius: BussnRadius.tileAll,
            border: Border.all(color: BussnColors.yellowFieldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: BussnColors.yellowFieldText,
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.sm),
                  Expanded(
                    child: Text(
                      'Belum disarankan: selesaikan dulu langkah perbaikan.',
                      style: BussnTypography.body14Medium.copyWith(
                        color: BussnColors.yellowFieldText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.xs),
              Text(
                'Gerbang kesiapan (skor >= 75, keyakinan Tinggi, bebas masalah Tinggi R05–R07) belum terpenuhi.',
                style: BussnTypography.caption12.copyWith(
                  color: BussnColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BussnSpacing.lg),
      ],

      // 1. Pilih tujuan pertumbuhan dengan art target / chartUp
      BussnStaggeredEnter(
        index: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Pilih tujuan pertumbuhan', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Rencana 12 minggu (3 tahap) akan disesuaikan dengan pilihanmu.',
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
                      _refreshProjection();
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

      // 2. Proyeksi modal berentang & asumsi yang bisa diubah pengguna (PRD F-05)
      BussnStaggeredEnter(
        index: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('2. Perkiraan rentang modal', style: BussnTypography.title16),
            const SizedBox(height: 2),
            Text(
              'Ubah asumsi investasi atau cadangan modal kerja untuk melihat proyeksi rentang dari server.',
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
                    onTap: () => _applyPresetRange(range),
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),

            // Panel asumsi proyeksi modal yang dapat diubah pengguna (PRD F-05)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surface,
                borderRadius: BussnRadius.tileAll,
                border: Border.all(color: BussnColors.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Asumsi Proyeksi Modal',
                    style: BussnTypography.body14Medium.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  _AssumptionStepperRow(
                    label: 'Investasi min',
                    valueText: formatRupiah(_minInvestRp),
                    onDecrement: () => _adjustMinInvest(-2500000),
                    onIncrement: () => _adjustMinInvest(2500000),
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  _AssumptionStepperRow(
                    label: 'Investasi maks',
                    valueText: formatRupiah(_maxInvestRp),
                    onDecrement: () => _adjustMaxInvest(-2500000),
                    onIncrement: () => _adjustMaxInvest(2500000),
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  Text(
                    'Cadangan modal kerja (ditambah cadangan 10%):',
                    style: BussnTypography.caption12,
                  ),
                  const SizedBox(height: BussnSpacing.xs),
                  Wrap(
                    spacing: BussnSpacing.sm,
                    runSpacing: BussnSpacing.xs,
                    children: [
                      BussnChip(
                        label: '1 bulan pengeluaran',
                        selected: _workingCapitalMonths == 1,
                        onTap: () => _setWorkingCapitalMonths(1),
                      ),
                      BussnChip(
                        label: '2 bulan pengeluaran',
                        selected: _workingCapitalMonths == 2,
                        onTap: () => _setWorkingCapitalMonths(2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.md),

            // Kartu hasil proyeksi rentang min–maks dari repository + disclaimer wajib F-05
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.tileAll,
                boxShadow: BussnShadows.soft,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estimasi Total Kebutuhan Modal',
                    style: BussnTypography.caption12.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    proj?.rangeText ?? _selectedCapital,
                    style: BussnTypography.tabular(
                      BussnTypography.title16.copyWith(
                        fontWeight: FontWeight.w800,
                        color: BussnColors.textAccentLink,
                      ),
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
                  if (proj != null) ...[
                    const SizedBox(height: BussnSpacing.sm + 2),
                    Text(
                      proj.workingCapitalText,
                      style: BussnTypography.tabular(BussnTypography.caption12),
                    ),
                    Text(
                      proj.reserveBufferText,
                      style: BussnTypography.tabular(BussnTypography.caption12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Perkiraan balik modal: ${proj.paybackText}',
                      style: BussnTypography.caption12.copyWith(
                        color: proj.paybackWarning != null
                            ? BussnColors.scoreRedText
                            : BussnColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (proj.paybackWarning != null)
                      Text(
                        proj.paybackWarning!,
                        style: BussnTypography.caption12.copyWith(
                          color: BussnColors.scoreRedText,
                        ),
                      ),
                  ],
                  const SizedBox(height: BussnSpacing.sm),
                  Text(
                    proj?.disclaimerText ??
                        'Rentang ini perkiraan, bukan jaminan pembiayaan.',
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.xl),

      // 3. Peta 3 tahap 12 minggu (Minggu 1–4, 5–8, 9–12)
      Text(
        '3. Peta 3 Tahap 12 Minggu (${selectedGoal.label} • $_selectedCapital)',
        style: BussnTypography.title16,
      ),
      const SizedBox(height: BussnSpacing.md),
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
          'Tersimpan lokal: ${savedPlan.savedAtText}',
          style: BussnTypography.caption12.copyWith(
            color: BussnColors.scoreGreenText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
      const SizedBox(height: BussnSpacing.md),
      BussnButton(
        label: 'Simpan Rencana',
        leadingIcon: Icons.bookmark_added_outlined,
        onPressed: () async {
          await ref.read(bussnAppProvider.notifier).saveGrowthPlan(
                GrowthPlanData(
                  goalId: _selectedGoalId,
                  capitalRange: _selectedCapital,
                  minInvestRp: _minInvestRp,
                  maxInvestRp: _maxInvestRp,
                  workingCapitalMonths: _workingCapitalMonths,
                  savedAtText:
                      '${selectedGoal.label} • ${proj?.rangeText ?? _selectedCapital}',
                ),
              );
          if (!mounted) return;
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
                  'Rencana "${selectedGoal.label}" (${proj?.rangeText ?? _selectedCapital}) tersimpan lokal.',
                  style: BussnTypography.body14.copyWith(
                    color: BussnColors.textOnDark,
                  ),
                ),
              ),
            );
        },
      ),
    ];
  }
}

class _AssumptionStepperRow extends StatelessWidget {
  const _AssumptionStepperRow({
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: BussnSpacing.sm,
      runSpacing: BussnSpacing.xs,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: BussnTypography.caption12),
            Text(
              valueText,
              style: BussnTypography.tabular(
                BussnTypography.body14Medium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MiniIconStepButton(
              icon: Icons.remove_rounded,
              semanticLabel: 'Kurangi $label',
              onTap: onDecrement,
            ),
            const SizedBox(width: BussnSpacing.xs + 2),
            _MiniIconStepButton(
              icon: Icons.add_rounded,
              semanticLabel: 'Tambah $label',
              onTap: onIncrement,
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniIconStepButton extends StatelessWidget {
  const _MiniIconStepButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: BussnColors.bgWarm,
          borderRadius: BussnRadius.inputAll,
          border: Border.all(color: BussnColors.border),
        ),
        child: Icon(icon, size: 18, color: BussnColors.textPrimary),
      ),
    );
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
