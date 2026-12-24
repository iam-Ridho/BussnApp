import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';
import 'bussn_illustration.dart';

/// Varian arah coretan sinar diagonal di latar belakang agar tiap layar tidak monoton.
enum BussnRays { topRight, topLeft, bottomRight, split, none }

/// Logo BussnApp berdasarkan gambar 195143.png dan 201637.png:
/// daun hijau muda di atas mangkuk/koin emas + wordmark BussnApp.
class BussnLogo extends StatelessWidget {
  const BussnLogo({
    super.key,
    this.iconSize = 26,
    this.showWordmark = true,
  });

  final double iconSize;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size.square(iconSize),
          painter: _BussnLogoMarkPainter(),
        ),
        if (showWordmark) ...[
          const SizedBox(width: BussnSpacing.sm),
          Flexible(
            child: Text(
              'BussnApp',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BussnTypography.title16.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BussnLogoMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bowlPaint = Paint()
      ..color = BussnColors.primaryPressed
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round;

    final bowlRect = Rect.fromLTWH(w * 0.14, h * 0.34, w * 0.72, h * 0.56);
    canvas.drawArc(bowlRect, 0.25, math.pi - 0.5, false, bowlPaint);

    final innerArcPaint = Paint()
      ..color = BussnColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.10
      ..strokeCap = StrokeCap.round;
    final innerRect = Rect.fromLTWH(w * 0.28, h * 0.45, w * 0.44, h * 0.32);
    canvas.drawArc(innerRect, 0.3, math.pi - 0.6, false, innerArcPaint);

    final leafLeft = Path()
      ..moveTo(w * 0.48, h * 0.54)
      ..quadraticBezierTo(w * 0.18, h * 0.46, w * 0.20, h * 0.20)
      ..quadraticBezierTo(w * 0.46, h * 0.22, w * 0.48, h * 0.54)
      ..close();
    canvas.drawPath(leafLeft, Paint()..color = BussnColors.brandLeafGreen);

    final leafRight = Path()
      ..moveTo(w * 0.50, h * 0.52)
      ..quadraticBezierTo(w * 0.52, h * 0.16, w * 0.82, h * 0.12)
      ..quadraticBezierTo(w * 0.80, h * 0.46, w * 0.50, h * 0.52)
      ..close();
    canvas.drawPath(leafRight, Paint()..color = const Color(0xFF39A844));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Latar belakang krem kertas hangat (`pageWarm`) dengan pendar radial `glowWarm`
/// dan 5–7 coretan sinar diagonal bervariasi per layar (mengacu 201423.png & 201657.png).
class BussnWarmCanvas extends StatelessWidget {
  const BussnWarmCanvas({
    super.key,
    required this.child,
    this.rays = BussnRays.topRight,
    this.gradient,
  });

  final Widget child;
  final BussnRays rays;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: gradient ?? BussnGradients.pageWarm,
            ),
          ),
        ),
        if (rays != BussnRays.none)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WarmRaysBackdropPainter(rays: rays),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

class _WarmRaysBackdropPainter extends CustomPainter {
  const _WarmRaysBackdropPainter({required this.rays});

  final BussnRays rays;

  @override
  void paint(Canvas canvas, Size size) {
    switch (rays) {
      case BussnRays.topRight:
        _paintGlow(canvas, Offset(size.width * 0.94, size.height * 0.05), size.width * 0.72);
        _paintRayFan(
          canvas,
          anchor: Offset(size.width * 1.06, -size.height * 0.02),
          anglesDeg: const [125, 142, 158, 174, 192, 208],
          lengths: const [148, 122, 156, 114, 136, 98],
          widths: const [28, 22, 32, 24, 28, 22],
        );
      case BussnRays.topLeft:
        _paintGlow(canvas, Offset(size.width * 0.06, size.height * 0.06), size.width * 0.68);
        _paintRayFan(
          canvas,
          anchor: Offset(-size.width * 0.06, -size.height * 0.02),
          anglesDeg: const [-25, -8, 10, 26, 44, 60],
          lengths: const [130, 152, 116, 144, 120, 96],
          widths: const [24, 30, 22, 28, 24, 22],
        );
      case BussnRays.bottomRight:
        _paintGlow(canvas, Offset(size.width * 0.92, size.height * 0.88), size.width * 0.70);
        _paintRayFan(
          canvas,
          anchor: Offset(size.width * 1.05, size.height * 0.96),
          anglesDeg: const [198, 214, 230, 246, 262],
          lengths: const [146, 118, 158, 124, 104],
          widths: const [28, 22, 34, 26, 22],
        );
      case BussnRays.split:
        _paintGlow(canvas, Offset(size.width * 0.92, size.height * 0.06), size.width * 0.65);
        _paintGlow(canvas, Offset(size.width * 0.05, size.height * 0.78), size.width * 0.58);
        _paintRayFan(
          canvas,
          anchor: Offset(size.width * 1.04, -size.height * 0.01),
          anglesDeg: const [132, 152, 172, 194],
          lengths: const [140, 154, 118, 132],
          widths: const [28, 32, 24, 26],
        );
        _paintRayFan(
          canvas,
          anchor: Offset(-size.width * 0.06, size.height * 0.84),
          anglesDeg: const [-42, -22, -2],
          lengths: const [132, 112, 124],
          widths: const [26, 22, 28],
        );
      case BussnRays.none:
        break;
    }
  }

  void _paintGlow(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          BussnColors.glowWarm.withValues(alpha: 0.72),
          BussnColors.glowWarm.withValues(alpha: 0.22),
          BussnColors.glowWarm.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _paintRayFan(
    Canvas canvas, {
    required Offset anchor,
    required List<double> anglesDeg,
    required List<double> lengths,
    required List<double> widths,
  }) {
    final softRay = Paint()
      ..color = BussnColors.primarySoft.withValues(alpha: 0.45);
    final deepRay = Paint()
      ..color = BussnColors.primary.withValues(alpha: 0.14);

    for (int i = 0; i < anglesDeg.length; i++) {
      final angle = anglesDeg[i] * math.pi / 180;
      final len = lengths[i % lengths.length];
      final w = widths[i % widths.length];

      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.rotate(angle);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(24, -w / 2, len, w),
        Radius.circular(w * 0.34),
      );
      canvas.drawRRect(rrect, i.isEven ? softRay : deepRay);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _WarmRaysBackdropPainter oldDelegate) {
    return oldDelegate.rays != rays;
  }
}

/// Kartu sorotan amber organik (`amberFace` + kurva kanan `#FFC256` + lingkaran `#FFCA73`
/// + sorotan atas putih 18% + bayangan keycap `amberLip`) mengacu 201715.png.
/// Disiplin: tampil maksimal 1 per layar agar tetap berwibawa.
class OrganicAmberCard extends StatelessWidget {
  const OrganicAmberCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(BussnSpacing.lg),
    this.radius = BussnRadius.card,
    this.showBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: showBorder
              ? Border.all(
                  color: BussnColors.textPrimary.withValues(alpha: 0.20),
                )
              : null,
          boxShadow: BussnShadows.keycap(BussnColors.amberLip),
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: CustomPaint(
            painter: _OrganicAmberPainter(),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 1.5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: BussnColors.surface.withValues(alpha: 0.18),
                    ),
                  ),
                ),
                Padding(
                  padding: padding,
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrganicAmberPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Lapisan dasar gradasi amber hangat
    canvas.drawRect(
      rect,
      Paint()..shader = BussnGradients.amberFace.createShader(rect),
    );

    // Kurva organik lembut di kiri atas
    final wavePaint = Paint()..color = BussnColors.amberCardAccent;
    final leftWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.44, 0)
      ..quadraticBezierTo(
        size.width * 0.24,
        size.height * 0.42,
        0,
        size.height * 0.54,
      )
      ..close();
    canvas.drawPath(leftWave, wavePaint);

    // Kurva organik besar di kanan dari atas ke bawah (mengacu 201715.png)
    final rightWave = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.52, size.height)
      ..cubicTo(
        size.width * 0.74,
        size.height * 0.68,
        size.width * 0.72,
        size.height * 0.30,
        size.width * 0.62,
        0,
      )
      ..close();
    canvas.drawPath(rightWave, wavePaint);

    // Lingkaran aksen #FFCA73
    canvas.drawCircle(
      Offset(size.width * 0.56, size.height * 0.72),
      size.height * 0.24,
      Paint()..color = BussnColors.amberCardLight.withValues(alpha: 0.62),
    );
    canvas.drawCircle(
      Offset(size.width * 0.60, size.height * 0.36),
      15,
      Paint()..color = BussnColors.amberCardLight.withValues(alpha: 0.72),
    );

    // Dua lingkaran putih transparan bersisian di kanan bawah (persis 201715.png)
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.84),
      15,
      Paint()..color = BussnColors.surface.withValues(alpha: 0.78),
    );
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.84),
      15,
      Paint()..color = BussnColors.surface.withValues(alpha: 0.36),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Baris informasi di dalam OrganicAmberCard (mengacu 201715.png):
/// art/ikon 40 dp + label caption tinta 80% + nilai body bold + pemisah putih 35%.
class OrganicAmberRow extends StatelessWidget {
  const OrganicAmberRow({
    super.key,
    required this.label,
    required this.value,
    this.art,
    this.icon,
    this.showDivider = false,
  });

  final String label;
  final String value;
  final BussnArt? art;
  final IconData? icon;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: BussnSpacing.sm + 2),
            child: Container(
              height: 1,
              color: BussnColors.surface.withValues(alpha: 0.35),
            ),
          ),
        Row(
          children: [
            if (art != null)
              BussnIllustration(art: art!, size: 42)
            else
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: BussnColors.bgWarm,
                  borderRadius: BussnRadius.chipAll,
                ),
                child: Icon(
                  icon ?? Icons.storefront_rounded,
                  size: 20,
                  color: BussnColors.textPrimary,
                ),
              ),
            const SizedBox(width: BussnSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary.withValues(alpha: 0.80),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: BussnTypography.tabular(
                      BussnTypography.body14Medium.copyWith(
                        color: BussnColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
