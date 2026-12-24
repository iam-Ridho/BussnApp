import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

enum YellowFieldStatus { ok, ragu, sudahDicek }

/// Kolom form hasil OCR struk dengan 3 status: ok, ragu (#FFF3C4 + "Cek ulang"),
/// dan sudah_dicek (PRD 6.4). Mengubah teks atau mengetuk "Sudah benar" langsung mengubah status.
class YellowField extends StatefulWidget {
  const YellowField({
    super.key,
    required this.label,
    required this.initialValue,
    required this.status,
    this.onStatusChanged,
    this.onChanged,
    this.helperRagu = 'Angka kurang jelas di foto struk. Cek ulang dulu ya.',
  });

  final String label;
  final String initialValue;
  final YellowFieldStatus status;
  final ValueChanged<YellowFieldStatus>? onStatusChanged;
  final ValueChanged<String>? onChanged;
  final String helperRagu;

  @override
  State<YellowField> createState() => _YellowFieldState();
}

class _YellowFieldState extends State<YellowField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _markChecked() {
    widget.onStatusChanged?.call(YellowFieldStatus.sudahDicek);
  }

  @override
  Widget build(BuildContext context) {
    final isRagu = widget.status == YellowFieldStatus.ragu;
    final isChecked = widget.status == YellowFieldStatus.sudahDicek;

    final Color fillColor = isRagu
        ? BussnColors.yellowFieldBg
        : BussnColors.surfaceInput;
    final Color borderColor = isRagu
        ? BussnColors.yellowFieldBorder
        : isChecked
            ? BussnColors.scoreGreen
            : BussnColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: BussnSpacing.sm,
          runSpacing: BussnSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(widget.label, style: BussnTypography.body14Medium),
            if (isRagu)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: BussnColors.yellowFieldBg,
                  borderRadius: BussnRadius.pillAll,
                  border: Border.all(color: BussnColors.yellowFieldBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 14,
                      color: BussnColors.yellowFieldText,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Text(
                      'Cek ulang',
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.yellowFieldText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              )
            else if (isChecked)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: BussnColors.scoreGreenBg,
                  borderRadius: BussnRadius.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: BussnColors.scoreGreenText,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Text(
                      'Sudah dicek',
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.scoreGreenText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: BussnColors.surfaceCard,
                  borderRadius: BussnRadius.pillAll,
                  border: Border.all(color: BussnColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: BussnColors.textMuted,
                    ),
                    const SizedBox(width: BussnSpacing.xs),
                    Text(
                      'Terbaca jelas',
                      style: BussnTypography.caption12.copyWith(
                        color: BussnColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: BussnSpacing.sm),
        TextFormField(
          controller: _controller,
          style: BussnTypography.tabular(BussnTypography.body14Medium),
          onChanged: (value) {
            widget.onChanged?.call(value);
            if (isRagu) _markChecked();
          },
          decoration: InputDecoration(
            fillColor: fillColor,
            prefixIcon: isRagu
                ? const Icon(
                    Icons.warning_amber_rounded,
                    color: BussnColors.yellowFieldText,
                  )
                : isChecked
                    ? const Icon(
                        Icons.check_circle_outline_rounded,
                        color: BussnColors.scoreGreenText,
                      )
                    : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BussnRadius.inputAll,
              borderSide: BorderSide(
                color: borderColor,
                width: isRagu ? 1.6 : 1.1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BussnRadius.inputAll,
              borderSide: BorderSide(
                color: isRagu
                    ? BussnColors.yellowFieldBorder
                    : BussnColors.primaryPressed,
                width: 1.8,
              ),
            ),
          ),
        ),
        if (isRagu) ...[
          const SizedBox(height: BussnSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: BussnSpacing.sm,
              runSpacing: BussnSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  widget.helperRagu,
                  style: BussnTypography.caption12.copyWith(
                    color: BussnColors.yellowFieldText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (widget.onStatusChanged != null)
                  BussnPressable(
                    onTap: _markChecked,
                    semanticLabel: 'Tandai kolom ${widget.label} sudah benar',
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: BussnSpacing.touchMin,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BussnSpacing.md,
                            vertical: BussnSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: BussnColors.primary,
                            borderRadius: BussnRadius.pillAll,
                          ),
                          child: Text(
                            'Sudah benar',
                            style: BussnTypography.caption12.copyWith(
                              color: BussnColors.textPrimary,
                              fontWeight: FontWeight.w700,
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
      ],
    );
  }
}
