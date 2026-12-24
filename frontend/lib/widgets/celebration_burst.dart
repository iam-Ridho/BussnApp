import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Perayaan singkat satu kali (700 ms): 10 partikel coretan sinar emas & titik krem
/// memancar dari pusat + lingkaran centang mekar. Saat kurangi animasi aktif, hanya centang statis.
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({
    super.key,
    this.size = 64,
    this.replayKey = 0,
    this.showCheck = true,
  });

  final double size;
  final int replayKey;
  final bool showCheck;

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BussnMotion.saveSuccessDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(covariant CelebrationBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayKey != widget.replayKey) {
      _play();
    }
  }

  void _play() {
    if (BussnMotion.isReduced(context)) {
      _controller.value = 1.0;
    } else {
      _controller
        ..reset()
        ..forward();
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
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _CelebrationPainter(
              t: reduced ? 1.0 : _controller.value,
              reduced: reduced,
              showCheck: widget.showCheck,
            ),
          );
        },
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  const _CelebrationPainter({
    required this.t,
    required this.reduced,
    required this.showCheck,
  });

  final double t;
  final bool reduced;
  final bool showCheck;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.48;

    // 10 partikel memancar keluar (hilang lembut menjelang t=1)
    if (!reduced && t > 0.05 && t < 0.99) {
      final burstT = Curves.easeOutCubic.transform(t);
      final alpha = (1.0 - ((t - 0.35).clamp(0.0, 0.65) / 0.65)).clamp(0.0, 1.0);

      for (int i = 0; i < 10; i++) {
        final angle = (i * (2 * math.pi / 10)) - (math.pi / 2);
        final isRay = i.isEven;
        final dist = (maxR * 0.36) + (maxR * 0.62 * burstT);
        final p = Offset(
          center.dx + math.cos(angle) * dist,
          center.dy + math.sin(angle) * dist,
        );

        if (isRay) {
          canvas.save();
          canvas.translate(p.dx, p.dy);
          canvas.rotate(angle);
          final rayLen = (size.width * 0.13) * (1.0 - burstT * 0.45);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: rayLen.clamp(2.5, 12.0),
                height: (size.width * 0.055).clamp(2.0, 4.5),
              ),
              const Radius.circular(3),
            ),
            Paint()
              ..color = (i % 4 == 0
                      ? BussnColors.primary
                      : BussnColors.amberCard)
                  .withValues(alpha: alpha),
          );
          canvas.restore();
        } else {
          canvas.drawCircle(
            p,
            ((size.width * 0.045) * (1.0 - burstT * 0.3)).clamp(1.8, 4.0),
            Paint()
              ..color = (i % 3 == 0
                      ? BussnColors.scoreGreen
                      : BussnColors.primarySoft)
                  .withValues(alpha: alpha),
          );
        }
      }
    }

    if (!showCheck) return;

    // Lingkaran centang mekar
    final circleProgress = reduced
        ? 1.0
        : Curves.easeOutBack.transform((t / 0.55).clamp(0.0, 1.0));
    final badgeR = size.width * 0.30 * circleProgress;

    if (badgeR > 0) {
      // Lapis keycap halus di bawah lencana centang
      canvas.drawCircle(
        center + const Offset(0, 2),
        badgeR,
        Paint()..color = BussnColors.scoreGreen.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        center,
        badgeR,
        Paint()..color = BussnColors.scoreGreen,
      );
    }

    // Garis centang tergambar
    final checkProgress = reduced
        ? 1.0
        : Curves.easeOutCubic.transform(((t - 0.18) / 0.42).clamp(0.0, 1.0));
    if (checkProgress > 0) {
      final p1 = Offset(center.dx - badgeR * 0.42, center.dy + badgeR * 0.02);
      final p2 = Offset(center.dx - badgeR * 0.10, center.dy + badgeR * 0.34);
      final p3 = Offset(center.dx + badgeR * 0.46, center.dy - badgeR * 0.28);

      final path = Path()..moveTo(p1.dx, p1.dy);
      if (checkProgress < 0.45) {
        final s = checkProgress / 0.45;
        path.lineTo(
          p1.dx + (p2.dx - p1.dx) * s,
          p1.dy + (p2.dy - p1.dy) * s,
        );
      } else {
        final s = (checkProgress - 0.45) / 0.55;
        path.lineTo(p2.dx, p2.dy);
        path.lineTo(
          p2.dx + (p3.dx - p2.dx) * s,
          p2.dy + (p3.dy - p2.dy) * s,
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = BussnColors.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = (size.width * 0.055).clamp(2.2, 4.0)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.reduced != reduced ||
        oldDelegate.showCheck != showCheck;
  }
}
