import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Kotak placeholder memuat (skeleton) bernuansa krem hangat.
/// Satu-satunya animasi berulang yang diizinkan (memuat), dan langsung diam saat disableAnimations aktif.
class BussnSkeletonBox extends StatefulWidget {
  const BussnSkeletonBox({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.radius = BussnRadius.input,
  });

  final double height;
  final double width;
  final double radius;

  @override
  State<BussnSkeletonBox> createState() => _BussnSkeletonBoxState();
}

class _BussnSkeletonBoxState extends State<BussnSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BussnMotion.isReduced(context)) {
      _controller.stop();
      _controller.value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);
    if (reduced) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: BussnColors.skeletonBase,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          BussnColors.skeletonBase,
          BussnColors.skeletonHighlight,
          Curves.easeInOut.transform(_controller.value),
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Kartu contoh keadaan memuat (skeleton) untuk pratinjau kartu skor / ringkasan.
class BussnSkeletonCard extends StatelessWidget {
  const BussnSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sedang memuat data',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(BussnSpacing.lg),
        decoration: BoxDecoration(
          color: BussnColors.surfaceCard,
          borderRadius: BussnRadius.cardAll,
          border: Border.all(color: BussnColors.border),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                BussnSkeletonBox(width: 56, height: 56, radius: 999),
                SizedBox(width: BussnSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BussnSkeletonBox(height: 16, width: 150, radius: 8),
                      SizedBox(height: BussnSpacing.sm),
                      BussnSkeletonBox(height: 12, radius: 6),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: BussnSpacing.lg),
            BussnSkeletonBox(height: 12, radius: 6),
            SizedBox(height: BussnSpacing.sm),
            BussnSkeletonBox(height: 12, width: 200, radius: 6),
          ],
        ),
      ),
    );
  }
}
