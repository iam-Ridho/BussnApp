import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

/// Bilah skor satu indikator sesuai AI Insight (AI Consultant 4 di 210759.png).
/// Jika data belum cukup (score == null), tampil abu-krem tenang beserta keterangan syarat.
class IndicatorBar extends StatefulWidget {
  const IndicatorBar({
    super.key,
    required this.indicator,
    this.replayKey = 0,
  });

  final IndicatorSample indicator;
  final int replayKey;

  @override
  State<IndicatorBar> createState() => _IndicatorBarState();
}

class _IndicatorBarState extends State<IndicatorBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _fillAnimation;

  double get _target =>
      widget.indicator.score == null
          ? 0.0
          : (widget.indicator.score!.clamp(0, 100)) / 100.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BussnMotion.chartDuration,
    );
    _fillAnimation = Tween<double>(begin: 0, end: _target).animate(
      CurvedAnimation(parent: _controller, curve: BussnMotion.chartCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(covariant IndicatorBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayKey != widget.replayKey ||
        oldWidget.indicator.score != widget.indicator.score) {
      _play();
    }
  }

  void _play() {
    final reduced = BussnMotion.isReduced(context);
    _fillAnimation = Tween<double>(
      begin: reduced ? _target : 0.0,
      end: _target,
    ).animate(
      CurvedAnimation(parent: _controller, curve: BussnMotion.chartCurve),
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
    final score = widget.indicator.score;
    final hasData = score != null;
    final tier = hasData ? ScoreTier.fromScore(score) : null;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.md,
        vertical: BussnSpacing.md,
      ),
      decoration: BoxDecoration(
        color: BussnColors.surfaceCard,
        borderRadius: BussnRadius.tileAll,
        border: Border.all(color: BussnColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: hasData
                  ? BussnColors.primarySoft
                  : BussnColors.neutralDisabled,
              borderRadius: BussnRadius.chipAll,
            ),
            child: Icon(
              widget.indicator.icon,
              size: 20,
              color: hasData ? BussnColors.textPrimary : BussnColors.textMuted,
            ),
          ),
          const SizedBox(width: BussnSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: BussnSpacing.sm,
                    runSpacing: 2,
                    children: [
                      Text(
                        widget.indicator.name,
                        style: BussnTypography.body14Medium.copyWith(
                          color: hasData
                              ? BussnColors.textPrimary
                              : BussnColors.textMuted,
                        ),
                      ),
                      Text(
                        hasData ? '$score/100' : 'Data kurang',
                        style: BussnTypography.tabular(
                          BussnTypography.caption12.copyWith(
                            color: hasData
                                ? tier!.textColor
                                : BussnColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: BussnSpacing.sm),
                ClipRRect(
                  borderRadius: BussnRadius.pillAll,
                  child: SizedBox(
                    height: 10,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Container(
                          color: hasData
                              ? BussnColors.track
                              : BussnColors.neutralDisabled,
                        ),
                        if (hasData)
                          AnimatedBuilder(
                            animation: _fillAnimation,
                            builder: (context, _) {
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _fillAnimation.value.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: tier!.color,
                                    borderRadius: BussnRadius.pillAll,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                if (!hasData && widget.indicator.requirementNote != null) ...[
                  const SizedBox(height: BussnSpacing.xs),
                  Text(
                    widget.indicator.requirementNote!,
                    style: BussnTypography.caption12,
                  ),
                ] else if (hasData) ...[
                  const SizedBox(height: BussnSpacing.xs),
                  Text(
                    tier!.label,
                    style: BussnTypography.caption12.copyWith(
                      color: BussnColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
