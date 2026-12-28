import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'data/demo/demo_local_store.dart';
import 'router.dart';
import 'services/local_notifications_service.dart';
import 'state/app_providers.dart';
import 'theme/motion.dart';
import 'theme/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = DemoLocalStore();
  await store.hydrate();
  await LocalNotificationsService.instance.init();
  runApp(BussnApp(initialStore: store));
}

class BussnApp extends StatefulWidget {
  const BussnApp({
    super.key,
    this.router,
    this.initialStore,
  });

  /// Opsional untuk pengujian rute awal tertentu di widget/integration test.
  final GoRouter? router;

  /// Opsional: store yang sudah terhidrasi dari SharedPreferences saat startup.
  final DemoLocalStore? initialStore;

  @override
  State<BussnApp> createState() => _BussnAppState();
}

class _BussnAppState extends State<BussnApp> {
  late final ValueNotifier<bool> _reduceMotion;

  @override
  void initState() {
    super.initState();
    _reduceMotion = ValueNotifier<bool>(
      widget.initialStore?.preferences.reduceMotion ?? false,
    );
  }

  @override
  void dispose() {
    _reduceMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        if (widget.initialStore != null)
          demoLocalStoreProvider.overrideWithValue(widget.initialStore!),
      ],
      child: _BussnRootShell(
        reduceMotion: _reduceMotion,
        router: widget.router,
      ),
    );
  }
}

class _BussnRootShell extends ConsumerWidget {
  const _BussnRootShell({
    required this.reduceMotion,
    required this.router,
  });

  final ValueNotifier<bool> reduceMotion;
  final GoRouter? router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefReduced = ref.watch(
      bussnAppProvider.select((s) => s.preferences.reduceMotion),
    );

    return MotionPreferences(
      notifier: reduceMotion,
      child: ValueListenableBuilder<bool>(
        valueListenable: reduceMotion,
        builder: (context, manuallyReduced, _) {
          return MaterialApp.router(
            title: 'BussnApp',
            debugShowCheckedModeBanner: false,
            theme: BussnTheme.light(),
            routerConfig: router ?? bussnRouter,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final disableAnim =
                  mq.disableAnimations || manuallyReduced || prefReduced;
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
