import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Pratinjau grafik batang fl_chart dengan gerak "tumbuh dari sumbu" selama 500 ms
/// sesuai tabel gerak di 01_ATURAN_DESAIN.md.
class TrendChartPreview extends StatefulWidget {
  const TrendChartPreview({
    super.key,
    required this.bars,
    this.replayKey = 0,
    this.title = 'Tren Catatan Mingguan (Contoh)',
    this.unitLabel = 'x Rp100 rb',
    this.maxY = 10,
  });

  final List<TrendBarSample> bars;
  final int replayKey;
  final String title;
  final String unitLabel;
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.cardAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: BussnTypography.title16,
                ),
              ),
              Text(
                widget.unitLabel,
                style: BussnTypography.tabular(BussnTypography.caption12),
              ),
            ],
          ),
          const SizedBox(height: BussnSpacing.lg),
          SizedBox(
            height: 150,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = BussnMotion.isReduced(context)
                    ? 1.0
                    : BussnMotion.chartCurve.transform(_controller.value);
                return BarChart(
                  duration: Duration.zero,
                  BarChartData(
                    maxY: widget.maxY,
                    minY: 0,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: widget.maxY / 4,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: BussnColors.border,
                        strokeWidth: 1,
                        dashArray: [4, 4],
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(enabled: false),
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
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= widget.bars.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                widget.bars[idx].day,
                                style: BussnTypography.caption12.copyWith(
                                  color: BussnColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (int i = 0; i < widget.bars.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: widget.bars[i].value * t,
                              width: 18,
                              color: i == 5
                                  ? BussnColors.amberCard
                                  : BussnColors.primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: widget.maxY,
                                color: BussnColors.track,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
