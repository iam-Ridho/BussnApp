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
import '../widgets/disclaimer_banner.dart';

/// Layar Growth Plan terhubung ke DiagnosisRepository via Riverpod.
/// Status kunci mengikuti skenario aktif (tetap bisa pratinjau), pilihan tujuan & modal tersimpan lokal.
class GrowthScreen extends ConsumerStatefulWidget {
  const GrowthScreen({super.key});

  @override
  ConsumerState<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends ConsumerState<GrowthScreen> {
  bool? _manualUnlockedOverride;
  late String _selectedGoalId;
  late String _selectedCapital;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(bussnAppProvider).growthPlan;
    _selectedGoalId = saved.goalId;
    _selectedCapital = saved.capitalRange;
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final unlocked = _manualUnlockedOverride ?? appState.diagnosis.growthUnlocked;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Growth Plan'),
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
            // Pengalih pratinjau keadaan Terkunci / Terbuka
            Wrap(
              spacing: BussnSpacing.xs + 2,
              runSpacing: BussnSpacing.xs,
              children: [
                BussnChip(
                  label: 'Terkunci',
                  icon: Icons.lock_outline_rounded,
                  selected: !unlocked,
                  onTap: () => setState(() => _manualUnlockedOverride = false),
                ),
                BussnChip(
                  label: 'Terbuka',
                  icon: Icons.lock_open_rounded,
                  selected: unlocked,
                  onTap: () => setState(() => _manualUnlockedOverride = true),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.lg),

            if (!unlocked)
              ..._buildLockedView(appState.diagnosis)
            else
              ..._buildUnlockedView(appState.growthPlan),

            const SizedBox(height: BussnSpacing.lg),
            // Disclaimer wajib di layar Growth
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
        child: OrganicAmberCard(
          padding: const EdgeInsets.all(BussnSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: BussnColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  size: 32,
                  color: BussnColors.textPrimary,
                ),
              ),
              const SizedBox(height: BussnSpacing.md),
              Text(
                'Growth Plan masih terkunci',
                style: BussnTypography.h3_20.copyWith(
                  color: BussnColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BussnSpacing.sm),
              Text(
                diag.growthUnlockReason.isNotEmpty
                    ? diag.growthUnlockReason
                    : 'Lengkapi fondasi catatan usahamu terlebih dahulu agar rencana pertumbuhan 3 tahap benar-benar sesuai kondisimu.',
                style: BussnTypography.body14.copyWith(
                  color: BussnColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BussnSpacing.lg),
              _UnlockRequirementRow(
                done: scoreOk,
                text: 'Skor Kesiapan minimal 60 (saat ini ${diag.score})',
              ),
              const SizedBox(height: BussnSpacing.xs),
              _UnlockRequirementRow(
                done: diag.growthUnlocked,
                text: diag.scenario == DemoScenario.hariPertama
                    ? 'Minimal 30 hari data catatan (saat ini 1/30 hari)'
                    : 'Minimal 30 hari data catatan (saat ini 28/30 hari)',
              ),
              const SizedBox(height: BussnSpacing.lg),
              BussnButton(
                label: 'Lihat Pratinjau Terbuka',
                variant: BussnButtonVariant.secondaryDark,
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
    final selectedGoal = BussnDummyData4B.growthGoals.firstWhere(
      (g) => g.id == _selectedGoalId,
      orElse: () => BussnDummyData4B.growthGoals.first,
    );

    return [
      // 1. Pilih tujuan
      BussnStaggeredEnter(
        index: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Pilih tujuan pertumbuhan', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Rencana 3 tahap akan disesuaikan dengan pilihanmu.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              children: [
                for (final g in BussnDummyData4B.growthGoals)
                  BussnChip(
                    label: g.label,
                    icon: g.icon,
                    selected: _selectedGoalId == g.id,
                    onTap: () => setState(() => _selectedGoalId = g.id),
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(BussnSpacing.md),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.inputAll,
                border: Border.all(color: BussnColors.border),
              ),
              child: Text(
                selectedGoal.description,
                style: BussnTypography.body14,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.xl),

      // 2. Rentang modal
      BussnStaggeredEnter(
        index: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('2. Perkiraan rentang modal', style: BussnTypography.title16),
            const SizedBox(height: BussnSpacing.xs),
            Text(
              'Hanya sebagai pemandu persiapan, bukan pengajuan pembiayaan.',
              style: BussnTypography.caption12,
            ),
            const SizedBox(height: BussnSpacing.md),
            Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              children: [
                for (final range in BussnDummyData4B.growthCapitalRanges)
                  BussnChip(
                    label: range,
                    selected: _selectedCapital == range,
                    onTap: () => setState(() => _selectedCapital = range),
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: BussnSpacing.xl),

      // 3. Peta 3 tahap
      Text(
        '3. Peta 3 Tahap (${selectedGoal.label} • $_selectedCapital)',
        style: BussnTypography.title16,
      ),
      const SizedBox(height: BussnSpacing.md),
      for (int i = 0; i < BussnDummyData4B.growthStages.length; i++) ...[
        BussnStaggeredEnter(
          index: 2 + i,
          child: _GrowthStageCard(
            stage: BussnDummyData4B.growthStages[i],
          ),
        ),
        const SizedBox(height: BussnSpacing.md),
      ],

      if (savedPlan.savedAtText != null) ...[
        Text(
          'Tersimpan lokal: ${savedPlan.savedAtText}',
          style: BussnTypography.caption12.copyWith(
            color: BussnColors.scoreGreenText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: BussnSpacing.sm),
      ],
      BussnButton(
        label: 'Simpan Rencana',
        leadingIcon: Icons.bookmark_added_outlined,
        onPressed: () async {
          await ref.read(bussnAppProvider.notifier).saveGrowthPlan(
                GrowthPlanData(
                  goalId: _selectedGoalId,
                  capitalRange: _selectedCapital,
                  savedAtText: '${selectedGoal.label} • $_selectedCapital',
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
                  'Rencana "${selectedGoal.label}" ($_selectedCapital) tersimpan lokal.',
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

class _UnlockRequirementRow extends StatelessWidget {
  const _UnlockRequirementRow({
    required this.done,
    required this.text,
  });

  final bool done;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: BussnColors.surface,
        borderRadius: BussnRadius.chipAll,
      ),
      child: Row(
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 18,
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

class _GrowthStageCard extends StatelessWidget {
  const _GrowthStageCard({required this.stage});

  final GrowthStageSample stage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: BussnColors.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${stage.stageNumber}',
                style: BussnTypography.tabular(
                  BussnTypography.title16.copyWith(
                    color: BussnColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: BussnSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: BussnSpacing.sm,
                  runSpacing: 2,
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
        ],
      ),
    );
  }
}
