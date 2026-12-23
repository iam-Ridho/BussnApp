import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';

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

    // Mangkuk/busur emas bawah
    final bowlPaint = Paint()
      ..color = BussnColors.primaryPressed
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.round;

    final bowlRect = Rect.fromLTWH(w * 0.14, h * 0.34, w * 0.72, h * 0.56);
    canvas.drawArc(bowlRect, 0.25, math.pi - 0.5, false, bowlPaint);

    // Koin/garis lengkung kecil di dalam mangkuk
    final innerArcPaint = Paint()
      ..color = BussnColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.10
      ..strokeCap = StrokeCap.round;
    final innerRect = Rect.fromLTWH(w * 0.28, h * 0.45, w * 0.44, h * 0.32);
    canvas.drawArc(innerRect, 0.3, math.pi - 0.6, false, innerArcPaint);

    // Daun kiri hijau terang
    final leafLeft = Path()
      ..moveTo(w * 0.48, h * 0.54)
      ..quadraticBezierTo(w * 0.18, h * 0.46, w * 0.20, h * 0.20)
      ..quadraticBezierTo(w * 0.46, h * 0.22, w * 0.48, h * 0.54)
      ..close();
    canvas.drawPath(
      leafLeft,
      Paint()..color = BussnColors.brandLeafGreen,
    );

    // Daun kanan hijau lebih dalam
    final leafRight = Path()
      ..moveTo(w * 0.50, h * 0.52)
      ..quadraticBezierTo(w * 0.52, h * 0.16, w * 0.82, h * 0.12)
      ..quadraticBezierTo(w * 0.80, h * 0.46, w * 0.50, h * 0.52)
      ..close();
    canvas.drawPath(
      leafRight,
      Paint()..color = const Color(0xFF39A844),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Latar belakang krem hangat dengan aksen sinar/kelopak kuning pastel lembut
/// terinspirasi dari 195143.png, 201637.png, dan 201657.png.
class BussnWarmCanvas extends StatelessWidget {
  const BussnWarmCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  BussnColors.bgWarm,
                  BussnColors.bg,
                  BussnColors.bgWarm,
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _SunbeamBackdropPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _SunbeamBackdropPainter extends CustomPainter {
  const _SunbeamBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final softGold = Paint()
      ..color = BussnColors.primarySoft.withValues(alpha: 0.34);
    final lighterGold = Paint()
      ..color = BussnColors.primarySoft.withValues(alpha: 0.22);

    // Kelopak/sinar lembut di kanan atas
    canvas.save();
    canvas.translate(size.width * 0.92, size.height * 0.08);
    for (int i = 0; i < 4; i++) {
      canvas.save();
      canvas.rotate((i * math.pi / 2) + 0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-18, -96, 36, 92),
          const Radius.circular(18),
        ),
        softGold,
      );
      canvas.restore();
    }
    canvas.restore();

    // Gelombang lembut di sisi kiri bawah
    canvas.drawCircle(
      Offset(-size.width * 0.12, size.height * 0.62),
      size.width * 0.42,
      lighterGold,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartu amber hangat bermotif kurva organik (#FFAF2A + #FFC256 + #FFCA73)
/// mengacu pada Profil (201715.png), Detail Analisis (AI 5), dan Action Plan (210759.png).
class OrganicAmberCard extends StatelessWidget {
  const OrganicAmberCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(BussnSpacing.lg),
    this.radius = BussnRadius.tile,
    this.showBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: showBorder
            ? Border.all(
                color: BussnColors.textPrimary.withValues(alpha: 0.25),
              )
            : null,
        boxShadow: BussnShadows.tile,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: CustomPaint(
          painter: _OrganicAmberPainter(),
          child: Padding(
            padding: padding,
            child: child,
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
    // Lapisan dasar amber hangat
    canvas.drawRect(rect, Paint()..color = BussnColors.amberCard);

    // Kurva organik lapis kedua
    final wavePaint = Paint()..color = BussnColors.amberCardAccent;
    final leftWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.56, 0)
      ..quadraticBezierTo(
        size.width * 0.34,
        size.height * 0.55,
        0,
        size.height * 0.65,
      )
      ..close();
    canvas.drawPath(leftWave, wavePaint);

    final rightWave = Path()
      ..moveTo(size.width * 0.72, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.58, size.height)
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.45,
        size.width * 0.72,
        0,
      )
      ..close();
    canvas.drawPath(rightWave, wavePaint);

    // Lingkaran aksen lembut (seperti kartu profil 201715.png & Action Plan)
    canvas.drawCircle(
      Offset(size.width * 0.62, size.height * 0.78),
      size.height * 0.28,
      Paint()..color = BussnColors.amberCardLight.withValues(alpha: 0.65),
    );
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.84),
      14,
      Paint()..color = BussnColors.surface.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
