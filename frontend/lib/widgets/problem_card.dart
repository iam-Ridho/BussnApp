import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/tokens.dart';
import 'bussn_background.dart';
import 'bussn_button.dart';

/// Kartu masalah diagnosis memakai gaya kartu amber organik (#FFAF2A + #FFC256)
/// seperti Detail Analisis (AI Consultant 5 di 210759.png).
class ProblemCard extends StatelessWidget {
  const ProblemCard({
    super.key,
    required this.problem,
    required this.onConvertToAction,
  });

  final ProblemSample problem;
  final VoidCallback onConvertToAction;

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
          bg: BussnColors.surface,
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

    return OrganicAmberCard(
      radius: BussnRadius.tile,
      child: Column(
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
                  color: severity.bg,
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
                  color: BussnColors.bgWarm,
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
              color: BussnColors.textPrimary,
            ),
          ),
          const SizedBox(height: BussnSpacing.lg),
          BussnButton(
            label: 'Jadikan langkah',
            variant: BussnButtonVariant.secondaryDark,
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: onConvertToAction,
          ),
        ],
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
