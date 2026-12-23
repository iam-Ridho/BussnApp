import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Meteran skor cincin melingkar penuh (360°) sesuai gambar acuan 201423.png dan 210759.png.
/// Busur terisi & angka menghitung naik selama 600 ms; langsung ke nilai akhir jika kurangi animasi aktif.
class ScoreGauge extends StatefulWidget {
  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 152,
    this.strokeWidth = 13,
    this.subtitle = 'Skor Kesiapan',
    this.showPercentSign = true,
    this.replayKey = 0,
  });

  final int score;
  final double size;
  final double strokeWidth;
  final String subtitle;
  final bool showPercentSign;
  final int replayKey;

  @override
  State<ScoreGauge> createState() => _ScoreGaugeState();
}

class _ScoreGaugeState extends State<ScoreGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  double _fromFraction = 0.0;

  double get _targetFraction => (widget.score.clamp(0, 100)) / 100.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BussnMotion.gaugeDuration,
    );
    _animation = Tween<double>(begin: 0, end: _targetFraction).animate(
      CurvedAnimation(parent: _controller, curve: BussnMotion.gaugeCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animateToTarget(fromZero: true);
  }

  @override
  void didUpdateWidget(covariant ScoreGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayKey != widget.replayKey) {
      _animateToTarget(fromZero: true);
    } else if (oldWidget.score != widget.score) {
      _animateToTarget(fromZero: false);
    }
  }

  void _animateToTarget({required bool fromZero}) {
    final reduced = BussnMotion.isReduced(context);
    _fromFraction = fromZero ? 0.0 : _animation.value;
    _animation = Tween<double>(
      begin: reduced ? _targetFraction : _fromFraction,
      end: _targetFraction,
    ).animate(
      CurvedAnimation(parent: _controller, curve: BussnMotion.gaugeCurve),
    );

    if (reduced) {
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
    final tier = ScoreTier.fromScore(widget.score);

    return Semantics(
      label: 'Skor kesiapan usaha ${widget.score} dari 100, kategori ${tier.label}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, _) {
              final progress = _animation.value;
              final displayScore = (progress * 100).round();
              final activeTier = ScoreTier.fromScore(widget.score);

              return SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: Size.square(widget.size),
                      painter: _ScoreRingPainter(
                        progress: progress,
                        strokeWidth: widget.strokeWidth,
                        activeColor: activeTier.color,
                        trackColor: BussnColors.track,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(widget.strokeWidth + 10),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.showPercentSign
                                  ? '$displayScore%'
                                  : '$displayScore',
                              style: BussnTypography.h1_32.copyWith(
                                height: 1.05,
                                color: BussnColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle,
                              style: BussnTypography.caption12.copyWith(
                                color: BussnColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: BussnSpacing.sm),
          // Label kategori selalu disertai ikon & teks dengan kontras >= 4,5:1
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BussnSpacing.md,
              vertical: BussnSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: tier.softBg,
              borderRadius: BussnRadius.pillAll,
              border: Border.all(
                color: tier.color.withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tier.icon, size: 15, color: tier.textColor),
                const SizedBox(width: BussnSpacing.xs),
                Flexible(
                  child: Text(
                    tier.label,
                    style: BussnTypography.caption12.copyWith(
                      color: tier.textColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track penuh 360 derajat
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Busur progres melingkar dari jam 12 searah jarum jam
    if (progress > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final sweep = (progress.clamp(0.0, 1.0)) * math.pi * 2;
      canvas.drawArc(rect, -math.pi / 2, sweep, false, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Kartu Skor Utama bergaya Hasil Readiness Check (201423.png) yang responsif untuk layar kecil & skala 130%.
class ScoreHeroCard extends StatelessWidget {
  const ScoreHeroCard({
    super.key,
    required this.score,
    required this.summary,
    this.replayKey = 0,
  });

  final int score;
  final String summary;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(color: BussnColors.border),
        boxShadow: BussnShadows.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final useVertical = constraints.maxWidth < 280 || textScale > 1.22;

          final gauge = ScoreGauge(
            score: score,
            size: useVertical ? 148 : 124,
            strokeWidth: useVertical ? 13 : 11,
            replayKey: replayKey,
          );

          final info = Column(
            crossAxisAlignment:
                useVertical ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              Text(
                'Skor $score / 100',
                style: BussnTypography.tabular(BussnTypography.h3_20),
                textAlign: useVertical ? TextAlign.center : TextAlign.start,
              ),
              const SizedBox(height: BussnSpacing.sm),
              Text(
                summary,
                style: BussnTypography.body14.copyWith(
                  color: BussnColors.textMuted,
                ),
                textAlign: useVertical ? TextAlign.center : TextAlign.start,
              ),
            ],
          );

          if (useVertical) {
            return Column(
              children: [
                gauge,
                const SizedBox(height: BussnSpacing.lg),
                info,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              gauge,
              const SizedBox(width: BussnSpacing.lg),
              Expanded(child: info),
            ],
          );
        },
      ),
    );
  }
}
