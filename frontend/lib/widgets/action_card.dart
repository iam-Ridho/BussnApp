import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'bussn_background.dart';

/// Kartu Action Plan bergaya kartu amber organik (#FFAF2A + #FFC256)
/// sesuai layar Action Plan pada 210759.png. Mendukung toggle status & penanda terverifikasi data.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.action,
    this.onTap,
    this.onToggleComplete,
  });

  final ActionSample action;
  final VoidCallback? onTap;
  final VoidCallback? onToggleComplete;

  _ActionStatusStyle _statusStyle(ActionStatus status) {
    switch (status) {
      case ActionStatus.belumMulai:
        return const _ActionStatusStyle(
          label: 'Belum mulai',
          bg: BussnColors.surface,
          fg: BussnColors.textPrimary,
          icon: Icons.radio_button_unchecked_rounded,
        );
      case ActionStatus.sedangJalan:
        return const _ActionStatusStyle(
          label: 'Sedang jalan',
          bg: BussnColors.scoreYellowBg,
          fg: BussnColors.scoreYellowText,
          icon: Icons.timelapse_rounded,
        );
      case ActionStatus.selesai:
        return const _ActionStatusStyle(
          label: 'Selesai',
          bg: BussnColors.scoreGreenBg,
          fg: BussnColors.scoreGreenText,
          icon: Icons.check_circle_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusStyle = _statusStyle(action.status);
    final isDone = action.status == ActionStatus.selesai;

    return BussnPressable(
      onTap: onTap ?? onToggleComplete,
      semanticLabel: '${action.title}, status ${statusStyle.label}',
      child: OrganicAmberCard(
        radius: BussnRadius.tile,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: BussnColors.bgWarm,
                    borderRadius: BussnRadius.chipAll,
                  ),
                  child: Icon(
                    action.icon,
                    size: 20,
                    color: BussnColors.textPrimary,
                  ),
                ),
                const SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.title,
                        style: BussnTypography.title16.copyWith(
                          color: BussnColors.textPrimary,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: BussnSpacing.sm),
                      Wrap(
                        spacing: BussnSpacing.xs + 2,
                        runSpacing: BussnSpacing.xs,
                        children: [
                          if (action.isPriority)
                            _ActionPill(
                              label: 'Prioritas',
                              bg: BussnColors.surface,
                              fg: BussnColors.textPrimary,
                              icon: Icons.flag_rounded,
                            ),
                          _ActionPill(
                            label: statusStyle.label,
                            bg: statusStyle.bg,
                            fg: statusStyle.fg,
                            icon: statusStyle.icon,
                          ),
                          if (action.verifiedByData)
                            const _ActionPill(
                              label: 'Terverifikasi data',
                              bg: BussnColors.scoreGreenBg,
                              fg: BussnColors.scoreGreenText,
                              icon: Icons.verified_rounded,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: BussnSpacing.xs),
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: BussnColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: BussnSpacing.md),
            Divider(
              color: BussnColors.textPrimary.withValues(alpha: 0.16),
              height: 1,
            ),
            const SizedBox(height: BussnSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: BussnSpacing.sm,
                runSpacing: BussnSpacing.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: BussnColors.textPrimary,
                      ),
                      const SizedBox(width: BussnSpacing.xs),
                      Flexible(
                        child: Text(
                          action.targetDate,
                          style: BussnTypography.tabular(
                            BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (onToggleComplete != null)
                    BussnPressable(
                      onTap: onToggleComplete,
                      semanticLabel:
                          isDone ? 'Batalkan status selesai' : 'Tandai selesai',
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: BussnSpacing.touchMin,
                        ),
                        child: Center(
                          widthFactor: 1.0,
                          child: AnimatedSwitcher(
                            duration: BussnMotion.duration(
                              context,
                              const Duration(milliseconds: 220),
                            ),
                            child: Container(
                              key: ValueKey(isDone),
                              padding: const EdgeInsets.symmetric(
                                horizontal: BussnSpacing.md,
                                vertical: BussnSpacing.xs + 2,
                              ),
                              decoration: BoxDecoration(
                                color: isDone
                                    ? BussnColors.scoreGreen
                                    : BussnColors.darkAction,
                                borderRadius: BussnRadius.pillAll,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isDone
                                        ? Icons.check_rounded
                                        : Icons.done_all_rounded,
                                    size: 15,
                                    color: BussnColors.textOnDark,
                                  ),
                                  const SizedBox(width: BussnSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      isDone ? 'Selesai' : 'Tandai selesai',
                                      style: BussnTypography.caption12.copyWith(
                                        color: BussnColors.textOnDark,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.sm,
        vertical: BussnSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BussnRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: BussnSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: BussnTypography.caption12.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionStatusStyle {
  const _ActionStatusStyle({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData icon;
}
