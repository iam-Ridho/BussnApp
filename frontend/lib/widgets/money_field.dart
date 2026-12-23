import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/tokens.dart';

/// Input nominal Rupiah dengan pemisah ribuan otomatis (tanpa desimal),
/// gaya input krem pasir #F3E8CD dari gambar acuan 195143.png.
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hintText = '0',
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.onChanged,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String hintText;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: BussnTypography.body14Medium,
        ),
        const SizedBox(height: BussnSpacing.sm),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          enabled: enabled,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
            _RupiahThousandsFormatter(),
          ],
          style: BussnTypography.tabular(
            BussnTypography.title16.copyWith(
              fontWeight: FontWeight.w700,
              color: enabled ? BussnColors.textPrimary : BussnColors.textMuted,
            ),
          ),
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            helperMaxLines: 2,
            helperStyle: BussnTypography.caption12,
            errorText: errorText,
            errorMaxLines: 3,
            fillColor:
                enabled ? BussnColors.surfaceInput : BussnColors.neutralDisabled,
            prefixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: BussnSpacing.touchMin,
            ),
            prefixIcon: Center(
              widthFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.only(left: BussnSpacing.md, right: BussnSpacing.xs),
                child: Text(
                  'Rp',
                  style: BussnTypography.body14Medium.copyWith(
                    color: BussnColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pemformat tampilan pemisah ribuan titik untuk input Rupiah (murni format teks).
class _RupiahThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }
    final cleaned = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final formatted = _addDots(cleaned);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _addDots(String raw) {
    final buffer = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final posFromRight = raw.length - i;
      buffer.write(raw[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }
}
