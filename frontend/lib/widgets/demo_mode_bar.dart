import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Kontrol segmented ramping untuk pemilih mode/simulasi demo (tanpa menambah Scrollable baru).
/// Mempertahankan teks tombol persis agar seluruh alur & pengujian tetap jalan, sambil
/// menghilangkan kesan chip QA/debug yang boros tempat.
class DemoModeBar extends StatelessWidget {
  const DemoModeBar({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelect,
    this.label,
    this.trailing,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String? label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final dur = BussnMotion.duration(context, const Duration(milliseconds: 200));

    final segmented = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: BussnColors.surfaceNav.withValues(alpha: 0.78),
        borderRadius: BussnRadius.pillAll,
        border: Border.all(color: BussnColors.border.withValues(alpha: 0.75)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < options.length; i++)
            Flexible(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  BussnMotion.lightHaptic();
                  onSelect(i);
                },
                child: Semantics(
                  button: true,
                  selected: i == selectedIndex,
                  label: options[i],
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: BussnSpacing.touchMin - 8,
                    ),
                    child: AnimatedContainer(
                      duration: dur,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: BussnSpacing.sm + 2,
                        vertical: BussnSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? BussnColors.surface
                            : Colors.transparent,
                        borderRadius: BussnRadius.pillAll,
                        boxShadow: i == selectedIndex
                            ? const [
                                BoxShadow(
                                  color: Color(0x141F2430),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : const [],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          options[i],
                          maxLines: 1,
                          style: BussnTypography.caption12.copyWith(
                            color: i == selectedIndex
                                ? BussnColors.textPrimary
                                : BussnColors.textMuted,
                            fontWeight: i == selectedIndex
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (label == null && trailing == null) {
      return SizedBox(width: double.infinity, child: segmented);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: BussnTypography.caption12.copyWith(
              color: BussnColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: BussnSpacing.sm),
        ],
        Expanded(child: segmented),
        if (trailing != null) ...[
          const SizedBox(width: BussnSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}
