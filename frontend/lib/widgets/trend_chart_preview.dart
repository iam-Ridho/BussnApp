import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Grafik garis tren halus beranimasi kiri-ke-kanan (550 ms) dengan area gradasi emas
/// transparan, tooltip sentuh interaktif, dan badge granularitas (PRD D-04).
class TrendChartPreview extends StatefulWidget {
  const TrendChartPreview({
    super.key,
    required this.bars,
    this.replayKey = 0,
    this.title = 'Tren Catatan Mingguan (Contoh)',
    this.unitLabel = 'x Rp100 rb',
    this.granularityLabel,
    this.maxY = 10,
  });

  final List<TrendBarSample> bars;
  final int replayKey;
  final String title;
  final String unitLabel;
  final String? granularityLabel;
  final double maxY;

  @override
  State<TrendChartPreview> createState() => _TrendChartPreviewState();
}

class _TrendChartPreviewState extends State<TrendChartPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BussnMotion.chartDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(covariant TrendChartPreview oldWidget) {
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
    final count = widget.bars.length;
    final maxX = count > 1 ? (count - 1).toDouble() : 1.0;
    final highestBar = count == 0
        ? 0.0
        : widget.bars
            .map((b) => b.value)
            .reduce((a, b) => a > b ? a : b);
    final effectiveMaxY =
        highestBar > widget.maxY ? (highestBar * 1.15) : widget.maxY;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surface,
        borderRadius: BussnRadius.cardAll,
        boxShadow: BussnShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: BussnTypography.title16,
          ),
          const SizedBox(height: BussnSpacing.xs + 2),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (widget.granularityLabel != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BussnSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: BussnColors.primarySoft,
                    borderRadius: BussnRadius.pillAll,
                  ),
                  child: Text(
                    widget.granularityLabel!,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BussnSpacing.sm,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: BussnColors.bgWarm,
                  borderRadius: BussnRadius.pillAll,
                ),
                child: Text(
                  widget.unitLabel,
                  style: BussnTypography.tabular(BussnTypography.caption12),
                ),
              ),
            ],
          ),
          const SizedBox(height: BussnSpacing.lg),
          RepaintBoundary(
            child: SizedBox(
              height: 158,
              child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = BussnMotion.isReduced(context)
                    ? 1.0
                    : BussnMotion.chartCurve.transform(_controller.value);
                final revealX = (t * maxX).clamp(0.0, maxX);

                final spots = <FlSpot>[];
                for (int i = 0; i < count; i++) {
                  final x = i.toDouble();
                  if (x <= revealX) {
                    spots.add(FlSpot(x, widget.bars[i].value));
                  } else if (i > 0) {
                    final prevX = (i - 1).toDouble();
                    final prevY = widget.bars[i - 1].value;
                    final nextY = widget.bars[i].value;
                    final frac = ((revealX - prevX) / (x - prevX)).clamp(0.0, 1.0);
                    if (frac > 0) {
                      spots.add(FlSpot(revealX, prevY + (nextY - prevY) * frac));
                    }
                    break;
                  }
                }
                if (spots.isEmpty && count > 0) {
                  spots.add(FlSpot(0, widget.bars.first.value));
                }

                return LineChart(
                  duration: Duration.zero,
                  LineChartData(
                    minX: 0,
                    maxX: maxX,
                    minY: 0,
                    maxY: effectiveMaxY,
                    clipData: const FlClipData.none(),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: effectiveMaxY / 4,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: BussnColors.hairline,
                        strokeWidth: 1,
                        dashArray: [4, 4],
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      enabled: true,
                      handleBuiltInTouches: true,
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => BussnColors.darkAction,
                        getTooltipItems: (touchedSpots) => touchedSpots
                            .map(
                              (s) {
                                final idx = s.x.round().clamp(0, count - 1);
                                final day = count > 0 ? widget.bars[idx].day : '';
                                final val = s.y
                                    .toStringAsFixed(1)
                                    .replaceAll('.', ',');
                                return LineTooltipItem(
                                  '$day: $val ${widget.unitLabel}',
                                  BussnTypography.tabular(
                                    BussnTypography.caption12.copyWith(
                                      color: BussnColors.textOnDark,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                );
                              },
                            )
                            .toList(),
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final idx = value.round();
                            if ((value - idx).abs() > 0.01 ||
                                idx < 0 ||
                                idx >= count) {
                              return const SizedBox.shrink();
                            }
                            final isLast = idx == count - 1;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                widget.bars[idx].day,
                                style: BussnTypography.caption12.copyWith(
                                  color: isLast
                                      ? BussnColors.textPrimary
                                      : BussnColors.textMuted,
                                  fontWeight: isLast
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        curveSmoothness: 0.32,
                        barWidth: 3.5,
                        isStrokeCapRound: true,
                        gradient: const LinearGradient(
                          colors: [
                            BussnColors.primaryPressed,
                            BussnColors.primary,
                            BussnColors.amberCard,
                          ],
                        ),
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, barData) {
                            return spot == barData.spots.last;
                          },
                          getDotPainter: (spot, percent, barData, index) {
                            return FlDotCirclePainter(
                              radius: 6,
                              color: BussnColors.amberCard,
                              strokeWidth: 3,
                              strokeColor: BussnColors.surface,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              BussnColors.primary.withValues(alpha: 0.32),
                              BussnColors.primarySoft.withValues(alpha: 0.08),
                              BussnColors.primarySoft.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            ),
          ),
        ],
      ),
    );
  }
}
