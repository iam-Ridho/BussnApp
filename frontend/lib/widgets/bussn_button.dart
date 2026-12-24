import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

enum BussnButtonVariant { primary, secondaryCream, secondaryDark, outline }

/// Tombol keycap 3D khas BussnApp (mengacu 201602.png & 201657.png):
/// muka gradasi satu keluarga, tepi bawah solid lebih gelap (lip), sorotan atas tipis,
/// turun 3 px + lip menipis saat ditekan (100 ms + haptik). Kontras teks >= 4,5:1.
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
    final dur = BussnMotion.duration(context, BussnMotion.pressDuration);

    Color? bgColor;
    Gradient? bgGradient;
    final Color fgColor;
    Border? border;
    List<BoxShadow> shadows = const [];
    bool showTopHighlight = false;

    if (disabled) {
      bgColor = BussnColors.neutralDisabled;
      fgColor = BussnColors.textMuted;
      border = Border.all(color: BussnColors.border);
    } else {
      switch (widget.variant) {
        case BussnButtonVariant.primary:
          bgGradient = pressedNow
              ? BussnGradients.goldPressed
              : BussnGradients.goldFace;
          // Kontras #1F2430 pada #F5C242 = 9,37:1 (jauh di atas 4,5:1)
          fgColor = BussnColors.textPrimary;
          shadows = BussnShadows.keycap(
            BussnColors.primaryLip,
            pressed: pressedNow,
          );
          showTopHighlight = !pressedNow;
        case BussnButtonVariant.secondaryCream:
          bgColor = pressedNow
              ? BussnColors.surfaceInput
              : BussnColors.surfaceCard;
          fgColor = BussnColors.textPrimary;
          border = Border.all(color: BussnColors.border);
          shadows = BussnShadows.keycap(
            BussnColors.creamLip,
            pressed: pressedNow,
          );
          showTopHighlight = !pressedNow;
        case BussnButtonVariant.secondaryDark:
          bgColor = pressedNow
              ? const Color(0xFF141822)
              : BussnColors.darkAction;
          fgColor = BussnColors.textOnDark;
          shadows = BussnShadows.keycap(
            const Color(0xFF0E1118),
            pressed: pressedNow,
          );
        case BussnButtonVariant.outline:
          bgColor = pressedNow
              ? BussnColors.surfaceInput
              : BussnColors.surface;
          fgColor = BussnColors.textPrimary;
          border = Border.all(color: BussnColors.borderStrong, width: 1.2);
          shadows = pressedNow ? const [] : BussnShadows.tile;
      }
    }

    final displayLabel = widget.isLoading
        ? (widget.loadingLabel ?? 'Memproses...')
        : widget.label;

    final downActive = pressedNow && !reduced && !disabled;
    final targetScale = downActive ? 0.98 : 1.0;
    final targetDy = downActive ? 3.0 : 0.0;
    final minHeight =
        widget.variant == BussnButtonVariant.primary ? 52.0 : BussnSpacing.touchMin;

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
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: AnimatedContainer(
            duration: dur,
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, targetDy, 0),
            child: AnimatedScale(
              scale: targetScale,
              duration: dur,
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: dur,
                curve: Curves.easeOut,
                constraints: BoxConstraints(
                  minHeight: minHeight,
                  minWidth: widget.fullWidth
                      ? double.infinity
                      : BussnSpacing.touchMin,
                ),
                decoration: BoxDecoration(
                  color: bgGradient == null ? bgColor : null,
                  gradient: bgGradient,
                  borderRadius: BussnRadius.buttonAll,
                  border: border,
                  boxShadow: shadows,
                ),
                child: ClipRRect(
                  borderRadius: BussnRadius.buttonAll,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (showTopHighlight)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 1.6,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: BussnColors.surface.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: BussnSpacing.lg,
                          vertical: BussnSpacing.md,
                        ),
                        child: Row(
                          mainAxisSize: widget.fullWidth
                              ? MainAxisSize.max
                              : MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.isLoading) ...[
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    fgColor,
                                  ),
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
                            if (!widget.isLoading &&
                                widget.trailingIcon != null) ...[
                              const SizedBox(width: BussnSpacing.sm),
                              Icon(
                                widget.trailingIcon,
                                size: 18,
                                color: fgColor,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
