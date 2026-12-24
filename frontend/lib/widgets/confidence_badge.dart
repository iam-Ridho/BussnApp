import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Lencana tingkat keyakinan data (Rendah, Sedang, Tinggi) yang dapat diketuk
/// untuk membuka lembar penjelasan 4 faktor keyakinan (PRD 6.4).
class ConfidenceBadge extends StatelessWidget {
  const ConfidenceBadge({
    super.key,
    required this.sample,
    this.onTap,
  });

  final ConfidenceSample sample;
  final VoidCallback? onTap;

  _ConfidenceVisual _visual(ConfidenceLevel level) {
    switch (level) {
      case ConfidenceLevel.rendah:
        return const _ConfidenceVisual(
          label: 'Rendah',
          bg: BussnColors.scoreOrangeBg,
          fg: BussnColors.scoreOrangeText,
          border: BussnColors.scoreOrange,
          icon: Icons.info_outline_rounded,
        );
      case ConfidenceLevel.sedang:
        return const _ConfidenceVisual(
          label: 'Sedang',
          bg: BussnColors.scoreYellowBg,
          fg: BussnColors.scoreYellowText,
          border: BussnColors.primaryPressed,
          icon: Icons.timelapse_rounded,
        );
      case ConfidenceLevel.tinggi:
        return const _ConfidenceVisual(
          label: 'Tinggi',
          bg: BussnColors.scoreGreenBg,
          fg: BussnColors.scoreGreenText,
          border: BussnColors.scoreGreen,
          icon: Icons.verified_rounded,
        );
    }
  }

  void _openDetailSheet(BuildContext context) {
    final visual = _visual(sample.level);
    showBussnSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return Container(
          decoration: BoxDecoration(
            color: BussnColors.bgWarm,
            borderRadius: BussnRadius.sheetTop,
          ),
          padding: const EdgeInsets.fromLTRB(
            BussnSpacing.page,
            BussnSpacing.md,
            BussnSpacing.page,
            BussnSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BussnColors.borderStrong,
                    borderRadius: BussnRadius.pillAll,
                  ),
                ),
              ),
              const SizedBox(height: BussnSpacing.lg),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(BussnSpacing.sm),
                    decoration: BoxDecoration(
                      color: visual.bg,
                      borderRadius: BussnRadius.chipAll,
                    ),
                    child: Icon(visual.icon, color: visual.fg, size: 22),
                  ),
                  const SizedBox(width: BussnSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kenapa keyakinan ini ${visual.label}?',
                          style: BussnTypography.title16,
                        ),
                        Text(
                          sample.shortReason,
                          style: BussnTypography.caption12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BussnSpacing.lg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.lg),
                decoration: BoxDecoration(
                  color: BussnColors.surface,
                  borderRadius: BussnRadius.tileAll,
                  border: Border.all(color: BussnColors.border),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < sample.factors.length; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: BussnSpacing.sm),
                          child: Divider(),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sample.factors[i].label,
                              style: BussnTypography.body14.copyWith(
                                color: BussnColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: BussnSpacing.sm),
                          Flexible(
                            child: Text(
                              sample.factors[i].value,
                              textAlign: TextAlign.end,
                              style: BussnTypography.tabular(
                                BussnTypography.body14Medium,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: BussnSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(BussnSpacing.md),
                decoration: BoxDecoration(
                  color: BussnColors.primarySoft,
                  borderRadius: BussnRadius.inputAll,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: BussnColors.textPrimary,
                    ),
                    const SizedBox(width: BussnSpacing.sm),
                    Expanded(
                      child: Text(
                        sample.suggestion,
                        style: BussnTypography.body14Medium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _cleanedReason(String label) {
    final trimmed = sample.shortReason.trim();
    final prefix = '$label:';
    if (trimmed.toLowerCase().startsWith(prefix.toLowerCase())) {
      return trimmed.substring(prefix.length).trim();
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final visual = _visual(sample.level);
    final reason = _cleanedReason(visual.label);
    final labelText = '${visual.label}: $reason';

    return BussnPressable(
      onTap: onTap ?? () => _openDetailSheet(context),
      semanticLabel: 'Keyakinan $labelText. Ketuk untuk penjelasan.',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.md,
              vertical: BussnSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: visual.bg,
              borderRadius: BussnRadius.inputAll,
              border: Border.all(
                color: visual.border.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(visual.icon, size: 18, color: visual.fg),
                const SizedBox(width: BussnSpacing.sm),
                Flexible(
                  child: Text(
                    labelText,
                    style: BussnTypography.caption12.copyWith(
                      color: visual.fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: BussnSpacing.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: visual.fg,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfidenceVisual {
  const _ConfidenceVisual({
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
    required this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  final IconData icon;
}
