import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Chip filter atau kategori bergaya Action Plan (210759.png) dengan area sentuh >= 48 dp.
class BussnChip extends StatelessWidget {
  const BussnChip({
    super.key,
    required this.label,
    this.selected = false,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected ? BussnColors.primary : BussnColors.surfaceCard;
    final borderColor =
        selected ? BussnColors.primaryPressed : BussnColors.border;

    return BussnPressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
        child: Center(
          widthFactor: 1.0,
          child: AnimatedContainer(
            duration: BussnMotion.duration(context, BussnMotion.pressDuration),
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.md,
              vertical: BussnSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BussnRadius.pillAll,
              border: Border.all(color: borderColor, width: selected ? 1.4 : 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: BussnColors.textPrimary,
                  ),
                  const SizedBox(width: BussnSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip pertanyaan cepat bergaya Konsultasi AI (201445.png).
class PromptChip extends StatelessWidget {
  const PromptChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BussnPressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
        padding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: BussnSpacing.md,
        ),
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.inputAll,
          border: Border.all(color: BussnColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: BussnTypography.body14Medium,
              ),
            ),
            const SizedBox(width: BussnSpacing.sm),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: BussnColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tag transaksi (Usaha, Pribadi, Belum ditag) sesuai PRD 6.3 dengan ikon + teks.
enum TransactionTag {
  usaha(
    label: 'Usaha',
    icon: Icons.storefront_rounded,
    bgColor: BussnColors.scoreGreenBg,
    textColor: BussnColors.scoreGreenText,
    borderColor: BussnColors.scoreGreen,
  ),
  pribadi(
    label: 'Pribadi',
    icon: Icons.person_outline_rounded,
    bgColor: BussnColors.surfaceInput,
    textColor: BussnColors.textPrimary,
    borderColor: BussnColors.borderStrong,
  ),
  belumDitag(
    label: 'Belum ditag',
    icon: Icons.help_outline_rounded,
    bgColor: BussnColors.scoreYellowBg,
    textColor: BussnColors.scoreYellowText,
    borderColor: BussnColors.primaryPressed,
  );

  const TransactionTag({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.textColor,
    required this.borderColor,
  });

  final String label;
  final IconData icon;
  final Color bgColor;
  final Color textColor;
  final Color borderColor;
}

class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.tag,
    this.selected = false,
    this.onTap,
  });

  final TransactionTag tag;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tag.bgColor,
        borderRadius: BussnRadius.pillAll,
        border: Border.all(
          color: selected ? tag.borderColor : tag.borderColor.withValues(alpha: 0.45),
          width: selected ? 1.6 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tag.icon, size: 16, color: tag.textColor),
          const SizedBox(width: BussnSpacing.xs),
          Flexible(
            child: Text(
              tag.label,
              style: BussnTypography.caption12.copyWith(
                color: tag.textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;

    return BussnPressable(
      onTap: onTap,
      semanticLabel: 'Tag ${tag.label}',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: BussnSpacing.touchMin),
        child: Center(widthFactor: 1.0, child: content),
      ),
    );
  }
}
