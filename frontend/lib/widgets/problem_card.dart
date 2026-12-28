import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'bussn_background.dart';
import 'bussn_button.dart';

/// Kartu masalah diagnosis: `emphasis: true` memakai `OrganicAmberCard` (masalah #1),
/// sedangkan masalah berikutnya memakai kartu krem keycap agar sorotan utama tidak tumpul.
class ProblemCard extends StatelessWidget {
  const ProblemCard({
    super.key,
    required this.problem,
    required this.onConvertToAction,
    this.onSnooze,
    this.emphasis = true,
  });

  final ProblemSample problem;
  final VoidCallback onConvertToAction;
  final VoidCallback? onSnooze;
  final bool emphasis;

  _SeverityStyle _severityStyle(ProblemSeverity severity) {
    switch (severity) {
      case ProblemSeverity.tinggi:
        return const _SeverityStyle(
          label: 'Prioritas Tinggi',
          bg: BussnColors.scoreRedBg,
          fg: BussnColors.scoreRedText,
          icon: Icons.priority_high_rounded,
        );
      case ProblemSeverity.sedang:
        return const _SeverityStyle(
          label: 'Perlu Diperbaiki',
          bg: BussnColors.scoreOrangeBg,
          fg: BussnColors.scoreOrangeText,
          icon: Icons.warning_amber_rounded,
        );
      case ProblemSeverity.rendah:
        return const _SeverityStyle(
          label: 'Pantau Ringan',
          bg: BussnColors.surface,
          fg: BussnColors.textPrimary,
          icon: Icons.info_outline_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final severity = _severityStyle(problem.severity);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: BussnSpacing.sm,
          runSpacing: BussnSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: BussnSpacing.sm + 2,
                vertical: BussnSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: emphasis ? BussnColors.surface : severity.bg,
                borderRadius: BussnRadius.pillAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(severity.icon, size: 14, color: severity.fg),
                  const SizedBox(width: BussnSpacing.xs),
                  Flexible(
                    child: Text(
                      severity.label,
                      style: BussnTypography.caption12.copyWith(
                        color: severity.fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: BussnSpacing.sm + 2,
                vertical: BussnSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: emphasis
                    ? BussnColors.bgWarm
                    : BussnColors.surfaceNav,
                borderRadius: BussnRadius.pillAll,
              ),
              child: Text(
                problem.triggerText,
                style: BussnTypography.tabular(
                  BussnTypography.caption12.copyWith(
                    color: BussnColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: BussnSpacing.md),
        Text(
          problem.title,
          style: BussnTypography.title16.copyWith(
            color: BussnColors.textPrimary,
          ),
        ),
        const SizedBox(height: BussnSpacing.xs),
        Text(
          problem.description,
          style: BussnTypography.body14.copyWith(
            color: emphasis
                ? BussnColors.textPrimary
                : BussnColors.textMuted,
          ),
        ),
        const SizedBox(height: BussnSpacing.lg),
        BussnButton(
          label: 'Jadikan langkah',
          variant: emphasis
              ? BussnButtonVariant.secondaryDark
              : BussnButtonVariant.secondaryCream,
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: onConvertToAction,
        ),
        if (onSnooze != null) ...[
          const SizedBox(height: BussnSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: BussnPressable(
              onTap: onSnooze!,
              semanticLabel: 'Abaikan masalah selama 30 hari',
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm,
                  vertical: BussnSpacing.xs,
                ),
                child: Text(
                  'Abaikan 30 hari',
                  style: BussnTypography.caption12.copyWith(
                    color: emphasis
                        ? BussnColors.textPrimary
                        : BussnColors.textMuted,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );

    if (emphasis) {
      return OrganicAmberCard(
        radius: BussnRadius.card,
        child: body,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.cardAll,
          border: Border.all(color: BussnColors.border),
          boxShadow: BussnShadows.keycap(BussnColors.creamLip, pressed: true),
        ),
        child: body,
      ),
    );
  }
}

class _SeverityStyle {
  const _SeverityStyle({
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
