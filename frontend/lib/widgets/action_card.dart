import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'bussn_background.dart';

/// Kartu Action Plan: `emphasis: true` memakai `OrganicAmberCard` (maks 1 per layar),
/// sedangkan tugas lainnya memakai kartu krem keycap agar hierarki prioritas tegas.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.action,
    this.onTap,
    this.onToggleComplete,
    this.emphasis = true,
  });

  final ActionSample action;
  final VoidCallback? onTap;
  final VoidCallback? onToggleComplete;
  final bool emphasis;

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
    final useAmber = emphasis && !isDone;
    final titleColor = isDone
        ? BussnColors.textMuted
        : BussnColors.textPrimary;

    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: useAmber
                    ? BussnColors.bgWarm
                    : isDone
                        ? BussnColors.scoreGreenBg
                        : BussnColors.primarySoft,
                borderRadius: BussnRadius.chipAll,
              ),
              child: Icon(
                isDone ? Icons.check_rounded : action.icon,
                size: 20,
                color: isDone
                    ? BussnColors.scoreGreenText
                    : BussnColors.textPrimary,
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
                      color: titleColor,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: BussnSpacing.sm),
                  Wrap(
                    spacing: BussnSpacing.xs + 2,
                    runSpacing: BussnSpacing.xs,
                    children: [
                      if (action.isPriority && !isDone)
                        _ActionPill(
                          label: 'Prioritas',
                          bg: useAmber
                              ? BussnColors.surface
                              : BussnColors.primarySoft,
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
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Icon(
                Icons.chevron_right_rounded,
                color: titleColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: BussnSpacing.md),
        Container(
          height: 1,
          color: useAmber
              ? BussnColors.surface.withValues(alpha: 0.35)
              : BussnColors.hairline,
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
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: useAmber
                        ? BussnColors.textPrimary
                        : BussnColors.textMuted,
                  ),
                  const SizedBox(width: BussnSpacing.xs),
                  Flexible(
                    child: Text(
                      action.targetDate,
                      style: BussnTypography.tabular(
                        BussnTypography.caption12.copyWith(
                          color: useAmber
                              ? BussnColors.textPrimary
                              : BussnColors.textMuted,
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
                            vertical: BussnSpacing.xs + 3,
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
    );

    final Widget wrappedCard = useAmber
        ? OrganicAmberCard(
            radius: BussnRadius.card,
            child: cardContent,
          )
        : Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: AnimatedOpacity(
              opacity: isDone ? 0.80 : 1.0,
              duration: BussnMotion.duration(
                context,
                const Duration(milliseconds: 220),
              ),
              child: Container(
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: isDone ? BussnColors.bgWarm : BussnColors.surfaceCard,
                  borderRadius: BussnRadius.cardAll,
                  border: Border.all(
                    color: isDone
                        ? BussnColors.hairline
                        : BussnColors.border,
                  ),
                  boxShadow: isDone
                      ? const []
                      : BussnShadows.keycap(BussnColors.creamLip, pressed: true),
                ),
                child: cardContent,
              ),
            ),
          );

    return BussnPressable(
      onTap: onTap ?? onToggleComplete,
      semanticLabel: '${action.title}, status ${statusStyle.label}',
      child: AnimatedSwitcher(
        duration: BussnMotion.duration(
          context,
          const Duration(milliseconds: 260),
        ),
        child: KeyedSubtree(
          key: ValueKey('${action.id}-$useAmber-$isDone'),
          child: wrappedCard,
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
