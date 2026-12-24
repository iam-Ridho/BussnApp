import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Standar gerak BussnApp sesuai 01_ATURAN_DESAIN.md & brainstorming_poles.md.
/// Seluruh animasi menghormati MediaQuery.disableAnimations dan berjalan di transform/opacity (60 fps).
abstract final class BussnMotion {
  // Durasi standar dari tabel gerak 01_ATURAN_DESAIN.md
  static const Duration pressDuration = Duration(milliseconds: 100);
  static const double pressScale = 0.97;

  static const Duration pageTransitionDuration = Duration(milliseconds: 250);

  static const Duration cardEnterDuration = Duration(milliseconds: 250);
  static const Duration cardStaggerDelay = Duration(milliseconds: 40);
  static const int maxStaggerCount = 6;

  static const Duration sheetDuration = Duration(milliseconds: 300);
  static const Curve sheetCurve = Curves.easeOutBack;

  static const Duration gaugeDuration = Duration(milliseconds: 650);
  static const Curve gaugeCurve = Curves.easeOutCubic;

  static const Duration chartDuration = Duration(milliseconds: 550);
  static const Curve chartCurve = Curves.easeOutCubic;

  static const Duration saveSuccessDuration = Duration(milliseconds: 700);

  static const Duration navSlideDuration = Duration(milliseconds: 250);
  static const Curve navSlideCurve = Curves.easeOutCubic;

  static const Duration sunburstDuration = Duration(milliseconds: 320);

  /// Cek apakah pengguna mengaktifkan kurangi animasi (sistem atau saklar aplikasi).
  static bool isReduced(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Kembalikan Duration.zero saat animasi dikurangi agar langsung ke keadaan akhir.
  static Duration duration(BuildContext context, Duration normal) {
    return isReduced(context) ? Duration.zero : normal;
  }

  /// Helper durasi animasi satu kali (pop/bounce/sunburst).
  static Duration oneShot(BuildContext context, [int milliseconds = 280]) {
    return duration(context, Duration(milliseconds: milliseconds));
  }

  /// Haptik ringan untuk respons tombol ditekan.
  static void lightHaptic() {
    HapticFeedback.lightImpact();
  }

  /// Transisi pindah layar: pudar + geser vertikal halus 0,02 + skala 0,985→1 (250 ms),
  /// langsung tampil jika kurangi animasi aktif.
  static CustomTransitionPage<T> buildPage<T>({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      child: child,
      transitionDuration: pageTransitionDuration,
      reverseTransitionDuration: pageTransitionDuration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (isReduced(context)) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Pengendali global saklar "Kurangi animasi" yang menyuntikkan MediaQuery.disableAnimations.
class MotionPreferences extends InheritedNotifier<ValueNotifier<bool>> {
  const MotionPreferences({
    super.key,
    required ValueNotifier<bool> super.notifier,
    required super.child,
  });

  static ValueNotifier<bool>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MotionPreferences>()
        ?.notifier;
  }

  static bool isManuallyReduced(BuildContext context) {
    return maybeOf(context)?.value ?? false;
  }
}

/// Wrapper tekan taktil: turun 2 px + skala 0,97 + haptik ringan dalam 100 ms.
class BussnPressable extends StatefulWidget {
  const BussnPressable({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.enableHaptic = true,
    this.semanticLabel,
    this.pressDepth = 2.0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final bool enableHaptic;
  final String? semanticLabel;
  final double pressDepth;

  @override
  State<BussnPressable> createState() => _BussnPressableState();
}

class _BussnPressableState extends State<BussnPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = BussnMotion.isReduced(context);
    final active = widget.enabled && widget.onTap != null;
    final downNow = _pressed && !reduced;
    final targetScale = downNow ? BussnMotion.pressScale : 1.0;
    final targetY = downNow ? widget.pressDepth : 0.0;
    final dur = BussnMotion.duration(context, BussnMotion.pressDuration);

    return Semantics(
      button: active,
      enabled: active,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: active
            ? (_) {
                _setPressed(true);
                if (widget.enableHaptic) BussnMotion.lightHaptic();
              }
            : null,
        onTapUp: active ? (_) => _setPressed(false) : null,
        onTapCancel: active ? () => _setPressed(false) : null,
        onTap: active ? widget.onTap : null,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, targetY, 0),
          child: AnimatedScale(
            scale: targetScale,
            duration: dur,
            curve: Curves.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Animasi masuk berurutan untuk kartu pertama kali (jeda 40 ms, maks 6 kartu, 250 ms).
/// Menggunakan flutter_animate yang digerakkan AnimationController lokal agar langsung
/// aktif pada frame pertama dan tidak pernah terjebak transparan di SliverList.
class BussnStaggeredEnter extends StatefulWidget {
  const BussnStaggeredEnter({
    super.key,
    required this.index,
    required this.child,
    this.replayKey = 0,
  });

  final int index;
  final Widget child;
  final int replayKey;

  @override
  State<BussnStaggeredEnter> createState() => _BussnStaggeredEnterState();
}

class _BussnStaggeredEnterState extends State<BussnStaggeredEnter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  int get _clampedIndex =>
      widget.index.clamp(0, BussnMotion.maxStaggerCount - 1);

  Duration get _totalDuration =>
      BussnMotion.cardEnterDuration +
      (BussnMotion.cardStaggerDelay * _clampedIndex);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _totalDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(covariant BussnStaggeredEnter oldWidget) {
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
    if (BussnMotion.isReduced(context)) return widget.child;

    final delay = BussnMotion.cardStaggerDelay * _clampedIndex;

    return widget.child
        .animate(controller: _controller, autoPlay: false)
        .fadeIn(
          delay: delay,
          duration: BussnMotion.cardEnterDuration,
          curve: Curves.easeOutCubic,
        )
        .slideY(
          delay: delay,
          begin: 0.05,
          end: 0,
          duration: BussnMotion.cardEnterDuration,
          curve: Curves.easeOutCubic,
        );
  }
}

/// Modal sheet Catat naik dengan pegas halus (300 ms) dan menghormati disableAnimations.
Future<T?> showBussnSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final reduced = BussnMotion.isReduced(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: reduced
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: BussnMotion.sheetDuration,
            reverseDuration: Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          ),
    builder: builder,
  );
}
