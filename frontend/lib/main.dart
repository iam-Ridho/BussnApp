import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'router.dart';
import 'theme/motion.dart';
import 'theme/theme.dart';

void main() {
  runApp(const BussnApp());
}

class BussnApp extends StatefulWidget {
  const BussnApp({super.key, this.router});

  /// Opsional untuk pengujian rute awal tertentu di widget test.
  final GoRouter? router;

  @override
  State<BussnApp> createState() => _BussnAppState();
}

class _BussnAppState extends State<BussnApp> {
  final ValueNotifier<bool> _reduceMotion = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _reduceMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MotionPreferences(
      notifier: _reduceMotion,
      child: ValueListenableBuilder<bool>(
        valueListenable: _reduceMotion,
        builder: (context, manuallyReduced, _) {
          return MaterialApp.router(
            title: 'BussnApp',
            debugShowCheckedModeBanner: false,
            theme: BussnTheme.light(),
            routerConfig: widget.router ?? bussnRouter,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final disableAnim = mq.disableAnimations || manuallyReduced;
              return MediaQuery(
                data: mq.copyWith(disableAnimations: disableAnim),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}
