import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Meteran skor cincin melingkar penuh (360°) sesuai gambar acuan 201423.png:
/// stroke 14 dp, track #F1E7D1, busur sweep gradient ujung bulat + titik bercahaya,
/// pil status menumpuk di bawah cincin, hitung naik 650 ms easeOutCubic + denyut halus 1 kali.
class ScoreGauge extends StatefulWidget {
  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 152,
    this.strokeWidth = 14,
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
    final reduced = BussnMotion.isReduced(context);

    return Semantics(
      label:
          'Skor kesiapan usaha ${widget.score} dari 100, kategori ${tier.label}',
      child: SizedBox(
        width: widget.size,
        height: widget.size + 14,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
              builder: (context, _) {
                final progress = _animation.value;
                final displayScore = (progress * 100).round();
                // Denyut halus 1 kali saat mencapai ujung (t: 0.82..1.0)
                double pulseScale = 1.0;
                if (!reduced && _controller.value > 0.82 && _controller.value < 1.0) {
                  final phase = ((_controller.value - 0.82) / 0.18).clamp(0.0, 1.0);
                  pulseScale = 1.0 + math.sin(phase * math.pi) * 0.025;
                }

                return Transform.scale(
                  scale: pulseScale,
                  child: SizedBox(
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
                            tier: tier,
                            trackColor: BussnColors.surfaceNav,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            widget.strokeWidth + 8,
                            widget.strokeWidth + 6,
                            widget.strokeWidth + 8,
                            widget.strokeWidth + 14,
                          ),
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
                                    height: 1.02,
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
                  ),
                );
              },
              ),
            ),

            // Pil status menumpuk manis di tepi bawah cincin (mengacu 201423.png)
            Positioned(
              bottom: 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.size + 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.sm + 2,
                    vertical: BussnSpacing.xs + 1,
                  ),
                  decoration: BoxDecoration(
                    color: tier == ScoreTier.cukupSiap
                        ? BussnColors.primary
                        : tier.softBg,
                    borderRadius: BussnRadius.pillAll,
                    border: Border.all(
                      color: tier == ScoreTier.cukupSiap
                          ? BussnColors.surface
                          : tier.color.withValues(alpha: 0.65),
                      width: tier == ScoreTier.cukupSiap ? 1.5 : 1.0,
                    ),
                    boxShadow: BussnShadows.tile,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tier.icon,
                          size: 14,
                          color: tier == ScoreTier.cukupSiap
                              ? BussnColors.textPrimary
                              : tier.textColor,
                        ),
                        const SizedBox(width: BussnSpacing.xs),
                        Text(
                          tier.label,
                          maxLines: 1,
                          style: BussnTypography.caption12.copyWith(
                            color: tier == ScoreTier.cukupSiap
                                ? BussnColors.textPrimary
                                : tier.textColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.tier,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final ScoreTier tier;
  final Color trackColor;

  List<Color> _sweepColors() {
    switch (tier) {
      case ScoreTier.cukupSiap:
        return const [
          BussnColors.primaryPressed,
          BussnColors.primary,
          BussnColors.primaryHighlight,
        ];
      case ScoreTier.siapBerkembang:
        return const [
          Color(0xFF176015),
          BussnColors.scoreGreen,
          BussnColors.brandLeafGreen,
        ];
      case ScoreTier.perluPerbaikan:
        return const [
          BussnColors.amberLip,
          BussnColors.scoreOrange,
          BussnColors.amberCardAccent,
        ];
      case ScoreTier.belumSiap:
        return const [
          BussnColors.scoreRedText,
          BussnColors.scoreRed,
          Color(0xFFEA6B6B),
        ];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track lembut #F1E7D1 penuh 360 derajat
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Busur progres melingkar bergradasi sweep dari jam 12 searah jarum jam
    if (progress > 0) {
      final clamped = progress.clamp(0.0, 1.0);
      final sweep = clamped * math.pi * 2;
      final colors = _sweepColors();

      final activePaint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [...colors, colors.first],
          stops: const [0.0, 0.45, 0.85, 1.0],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, -math.pi / 2, sweep, false, activePaint);

      // Titik ujung bercahaya halus
      final endAngle = -math.pi / 2 + sweep;
      final tip = Offset(
        center.dx + math.cos(endAngle) * radius,
        center.dy + math.sin(endAngle) * radius,
      );
      canvas.drawCircle(
        tip,
        strokeWidth * 0.56,
        Paint()..color = colors.last.withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        tip,
        strokeWidth * 0.24,
        Paint()..color = BussnColors.surface.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.tier != tier ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Kartu Skor Utama bergaya Hasil Readiness Check (201423.png) —
/// kartu krem lebar berbayangan `soft` tanpa border kaku, responsif untuk layar kecil & skala 130%.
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
      padding: const EdgeInsets.all(BussnSpacing.lg + 2),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        boxShadow: BussnShadows.soft,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final useVertical = constraints.maxWidth < 280 || textScale > 1.22;

          final gauge = ScoreGauge(
            score: score,
            size: useVertical ? 148 : 132,
            strokeWidth: useVertical ? 14 : 13,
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
