import 'package:go_router/go_router.dart';
import 'screens/gallery_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/register_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/motion.dart';

/// Membuat konfigurasi go_router BussnApp (Task 1 & Task 2).
/// Alur utama: /splash -> /onboarding -> /login (<-> /daftar) -> /setup -> /beranda.
/// Rute /galeri tetap tersedia untuk pratinjau seluruh komponen Task 1.
GoRouter createBussnRouter({
  String initialLocation = '/splash',
  bool splashAutoNavigate = true,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, _) => '/splash',
      ),
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: SplashScreen(autoNavigate: splashAutoNavigate),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: '/daftar',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: '/setup',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const SetupScreen(),
        ),
      ),
      GoRoute(
        path: '/beranda',
        pageBuilder: (context, state) {
          final isDayOne = state.uri.queryParameters['hari1'] == '1';
          return BussnMotion.buildPage(
            key: state.pageKey,
            child: HomeScreen(
              initialMode:
                  isDayOne ? HomeViewMode.hariPertama : HomeViewMode.isi,
            ),
          );
        },
      ),
      GoRoute(
        path: '/galeri',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const GalleryScreen(),
        ),
        routes: [
          GoRoute(
            path: 'transisi',
            pageBuilder: (context, state) => BussnMotion.buildPage(
              key: state.pageKey,
              child: const TransitionDemoScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}

final GoRouter bussnRouter = createBussnRouter();
