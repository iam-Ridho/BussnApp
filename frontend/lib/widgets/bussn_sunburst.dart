import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// 8 sinar matahari membulat (#F5C242 + #FFE093) di belakang ikon aktif / logo.
/// Saat menjadi aktif, mekar 0,6→1,0 + berputar 15° satu kali (320 ms easeOutBack).
class SunburstGlow extends StatefulWidget {
  const SunburstGlow({
    super.key,
    required this.size,
    required this.active,
    this.animateOnMount = false,
  });

  final double size;
  final bool active;
  final bool animateOnMount;

  @override
  State<SunburstGlow> createState() => _SunburstGlowState();
}

class _SunburstGlowState extends State<SunburstGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BussnMotion.sunburstDuration,
      value: widget.active && !widget.animateOnMount ? 1.0 : 0.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active) {
      if (BussnMotion.isReduced(context)) {
        _controller.value = 1.0;
      } else if (widget.animateOnMount && _controller.value == 0.0) {
        _controller.forward();
      }
    }
  }

  @override
  void didUpdateWidget(covariant SunburstGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) {
      if (BussnMotion.isReduced(context)) {
        _controller.value = 1.0;
      } else {
        _controller
          ..reset()
          ..forward();
      }
    } else if (oldWidget.active && !widget.active) {
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();

    final reduced = BussnMotion.isReduced(context);
    if (reduced) {
      return IgnorePointer(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: const _SunburstPainter(),
        ),
      );
    }

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOutBack.transform(_controller.value);
          final scale = 0.6 + (0.4 * t);
          final angle = (1 - _controller.value) * (-15 * math.pi / 180);
          return Opacity(
            opacity: _controller.value.clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: angle,
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: const _SunburstPainter(),
        ),
      ),
    );
  }
}

class _SunburstPainter extends CustomPainter {
  const _SunburstPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Pendar emas lembut di pusat
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          BussnColors.primarySoft.withValues(alpha: 0.92),
          BussnColors.primarySoft.withValues(alpha: 0.35),
          BussnColors.primarySoft.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, glowPaint);

    // 8 sinar membulat bergantian warna emas & pastel
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) - (math.pi / 8);
      final isMajor = i.isEven;
      final rayLen = radius * (isMajor ? 0.36 : 0.27);
      final rayThick = (size.width * (isMajor ? 0.105 : 0.08)).clamp(3.0, 10.0);
      final offsetFromCenter = radius * 0.54;

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(offsetFromCenter, 0),
          width: rayLen,
          height: rayThick,
        ),
        Radius.circular(rayThick / 2),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (isMajor ? BussnColors.primary : BussnColors.primarySoft)
              .withValues(alpha: isMajor ? 0.65 : 0.9),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
