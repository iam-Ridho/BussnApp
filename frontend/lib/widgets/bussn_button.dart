import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

enum BussnButtonVariant { primary, secondaryCream, secondaryDark, outline }

/// Tombol standar BussnApp dengan 4 keadaan: normal, ditekan (skala 0,97 + haptik 100 ms),
/// memuat, dan nonaktif. Area sentuh minimum 48 dp & kontras teks >= 4,5:1.
class BussnButton extends StatefulWidget {
  const BussnButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BussnButtonVariant.primary,
    this.isLoading = false,
    this.loadingLabel,
    this.leadingIcon,
    this.trailingIcon,
    this.fullWidth = true,
    this.forcePressedVisual = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final BussnButtonVariant variant;
  final bool isLoading;
  final String? loadingLabel;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool fullWidth;

  /// Khusus pratinjau keadaan "ditekan" di /galeri.
  final bool forcePressedVisual;

  bool get _isEnabled => onPressed != null && !isLoading;

  @override
  State<BussnButton> createState() => _BussnButtonState();
}

class _BussnButtonState extends State<BussnButton> {
  bool _isPressed = false;

  void _updatePressed(bool value) {
    if (!widget._isEnabled) return;
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);
    final pressedNow = _isPressed || widget.forcePressedVisual;
    final disabled = !widget._isEnabled && !widget.isLoading;

    final Color bgColor;
    final Color fgColor;
    Border? border;
    List<BoxShadow> shadows = const [];

    if (disabled) {
      bgColor = BussnColors.neutralDisabled;
      fgColor = BussnColors.textMuted;
      border = Border.all(color: BussnColors.border);
    } else {
      switch (widget.variant) {
        case BussnButtonVariant.primary:
          bgColor = pressedNow
              ? BussnColors.primaryPressed
              : BussnColors.primary;
          // Kontras #1F2430 pada #F5C242 = 9,37:1 (jauh di atas 4,5:1)
          fgColor = BussnColors.textPrimary;
          shadows = pressedNow ? const [] : BussnShadows.button;
        case BussnButtonVariant.secondaryCream:
          bgColor = pressedNow
              ? BussnColors.surfaceInput
              : BussnColors.surfaceCard;
          fgColor = BussnColors.textPrimary;
          border = Border.all(color: BussnColors.border);
          shadows = pressedNow ? const [] : BussnShadows.tile;
        case BussnButtonVariant.secondaryDark:
          bgColor = pressedNow
              ? const Color(0xFF141822)
              : BussnColors.darkAction;
          fgColor = BussnColors.textOnDark;
          shadows = pressedNow ? const [] : BussnShadows.button;
        case BussnButtonVariant.outline:
          bgColor = pressedNow
              ? BussnColors.surfaceInput
              : BussnColors.surface;
          fgColor = BussnColors.textPrimary;
          border = Border.all(color: BussnColors.borderStrong, width: 1.2);
      }
    }

    final displayLabel = widget.isLoading
        ? (widget.loadingLabel ?? 'Memproses...')
        : widget.label;

    final targetScale =
        (pressedNow && !reduced && !disabled) ? BussnMotion.pressScale : 1.0;

    return Semantics(
      button: true,
      enabled: widget._isEnabled,
      label: displayLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget._isEnabled
            ? (_) {
                _updatePressed(true);
                BussnMotion.lightHaptic();
              }
            : null,
        onTapUp: widget._isEnabled ? (_) => _updatePressed(false) : null,
        onTapCancel: widget._isEnabled ? () => _updatePressed(false) : null,
        onTap: widget._isEnabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: targetScale,
          duration: BussnMotion.duration(context, BussnMotion.pressDuration),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: BussnMotion.duration(context, BussnMotion.pressDuration),
            constraints: BoxConstraints(
              minHeight: BussnSpacing.touchMin,
              minWidth: widget.fullWidth ? double.infinity : BussnSpacing.touchMin,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.lg,
              vertical: BussnSpacing.md,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BussnRadius.buttonAll,
              border: border,
              boxShadow: shadows,
            ),
            child: Row(
              mainAxisSize:
                  widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.isLoading) ...[
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                    ),
                  ),
                  const SizedBox(width: BussnSpacing.sm),
                ] else if (widget.leadingIcon != null) ...[
                  Icon(widget.leadingIcon, size: 20, color: fgColor),
                  const SizedBox(width: BussnSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    displayLabel,
                    textAlign: TextAlign.center,
                    style: BussnTypography.body14Medium.copyWith(
                      color: fgColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!widget.isLoading && widget.trailingIcon != null) ...[
                  const SizedBox(width: BussnSpacing.sm),
                  Icon(widget.trailingIcon, size: 18, color: fgColor),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
