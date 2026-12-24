import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/action_card.dart';
import '../widgets/bussn_background.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/empty_state.dart';

/// Layar Action Plan terhubung ke DiagnosisRepository via Riverpod.
/// Status setiap kartu tersimpan lokal; ketuk kartu untuk ganti status atau ketuk "Tandai selesai".
class ActionPlanScreen extends ConsumerStatefulWidget {
  const ActionPlanScreen({super.key});

  @override
  ConsumerState<ActionPlanScreen> createState() => _ActionPlanScreenState();
}

class _ActionPlanScreenState extends ConsumerState<ActionPlanScreen> {
  String _filter = 'Semua';

  static const _filters = [
    'Semua',
    'Belum mulai',
    'Sedang jalan',
    'Selesai',
  ];

  List<ActionPlanData> _filterItems(List<ActionPlanData> items) {
    return items.where((item) {
      switch (_filter) {
        case 'Belum mulai':
          return item.status == ActionStatus.belumMulai;
        case 'Sedang jalan':
          return item.status == ActionStatus.sedangJalan;
        case 'Selesai':
          return item.status == ActionStatus.selesai;
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _setStatus(ActionPlanData current, ActionStatus nextStatus) async {
    BussnMotion.lightHaptic();
    await ref
        .read(bussnAppProvider.notifier)
        .updateActionStatus(current.id, nextStatus);
    if (!mounted) return;

    final statusLabel = switch (nextStatus) {
      ActionStatus.belumMulai => 'Belum mulai',
      ActionStatus.sedangJalan => 'Sedang jalan',
      ActionStatus.selesai => 'Selesai',
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BussnColors.darkAction,
          shape: RoundedRectangleBorder(borderRadius: BussnRadius.inputAll),
          content: Text(
            nextStatus == ActionStatus.selesai
                ? 'Mantap! "${current.title}" ditandai selesai.'
                : 'Status "${current.title}" diubah ke $statusLabel.',
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textOnDark,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _toggleComplete(ActionPlanData current) {
    final next = current.status == ActionStatus.selesai
        ? ActionStatus.sedangJalan
        : ActionStatus.selesai;
    return _setStatus(current, next);
  }

  Future<void> _cycleStatus(ActionPlanData current) {
    final next = switch (current.status) {
      ActionStatus.belumMulai => ActionStatus.sedangJalan,
      ActionStatus.sedangJalan => ActionStatus.selesai,
      ActionStatus.selesai => ActionStatus.belumMulai,
    };
    return _setStatus(current, next);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(bussnAppProvider.select((s) => s.actionPlans));
    final visible = _filterItems(items);
    final doneCount =
        items.where((e) => e.status == ActionStatus.selesai).length;
    final progress = items.isEmpty ? 0.0 : doneCount / items.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Action Plan'),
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
            Container(
              padding: const EdgeInsets.all(BussnSpacing.lg),
              decoration: BoxDecoration(
                color: BussnColors.surfaceCard,
                borderRadius: BussnRadius.cardAll,
                border: Border.all(color: BussnColors.border),
              ),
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
                        Text('Progres Langkah', style: BussnTypography.title16),
                        Text(
                          '$doneCount dari ${items.length} selesai',
                          style: BussnTypography.tabular(
                            BussnTypography.body14Medium.copyWith(
                              color: BussnColors.scoreGreenText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  ClipRRect(
                    borderRadius: BussnRadius.pillAll,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: BussnMotion.duration(
                        context,
                        BussnMotion.chartDuration,
                      ),
                      curve: BussnMotion.chartCurve,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: BussnColors.track,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            BussnColors.scoreGreen,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BussnSpacing.md),

            Wrap(
              spacing: BussnSpacing.xs + 2,
              runSpacing: BussnSpacing.xs,
              children: [
                for (final f in _filters)
                  BussnChip(
                    label: f,
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  ),
              ],
            ),
            const SizedBox(height: BussnSpacing.lg),

            if (visible.isEmpty)
              EmptyState(
                title: 'Belum ada langkah di status "$_filter"',
                message:
                    'Pilih filter Semua atau ubah status salah satu kartu untuk melihat daftar lengkap.',
                actionLabel: 'Tampilkan semua',
                onAction: () => setState(() => _filter = 'Semua'),
              )
            else
              for (int i = 0; i < visible.length; i++) ...[
                BussnStaggeredEnter(
                  index: i,
                  child: ActionCard(
                    action: visible[i].toActionSample(),
                    onTap: () => _cycleStatus(visible[i]),
                    onToggleComplete: () => _toggleComplete(visible[i]),
                  ),
                ),
                const SizedBox(height: BussnSpacing.md),
              ],
          ],
        ),
      ),
    );
  }
}
