import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';

/// Wadah tunggal berbayangan lembut (radius 20) dengan anak dipisahkan garis
/// tipis 1 px (`BussnColors.hairline`) inset 16 dp — menggantikan "sup kartu seragam".
class HairlineGroup extends StatelessWidget {
  const HairlineGroup({
    super.key,
    required this.children,
    this.backgroundColor = BussnColors.surface,
    this.radius = BussnRadius.card,
    this.padding = EdgeInsets.zero,
    this.dividerIndent = BussnSpacing.lg,
    this.showShadow = true,
    this.showBorder = false,
  });

  final List<Widget> children;
  final Color backgroundColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double dividerIndent;
  final bool showShadow;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: showBorder
            ? Border.all(color: BussnColors.border)
            : null,
        boxShadow: showShadow ? BussnShadows.soft : const [],
      ),
      child: Material(
        color: backgroundColor,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: dividerIndent),
                    child: Container(
                      height: 1,
                      color: BussnColors.hairline,
                    ),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
