import 'package:go_router/go_router.dart';
import 'domain/models/app_models.dart';
import 'screens/action_plan_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/csv_import_screen.dart';
import 'screens/daily_recap_screen.dart';
import 'screens/diagnosis_screen.dart';
import 'screens/gallery_screen.dart';
import 'screens/growth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/manual_expense_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/product_form_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/quick_sale_screen.dart';
import 'screens/receipt_confirm_screen.dart';
import 'screens/register_screen.dart';
import 'screens/report_pdf_preview_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/scan_receipt_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stock_screen.dart';
import 'screens/transactions_screen.dart';
import 'theme/motion.dart';

/// Konfigurasi go_router BussnApp (Task 1–5).
/// Semua layar terhubung ke state Riverpod & antarmuka repository.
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
        pageBuilder: (context, state) {
          final isEditMode = state.uri.queryParameters['mode'] == 'edit';
          return BussnMotion.buildPage(
            key: state.pageKey,
            child: SetupScreen(isEditMode: isEditMode),
          );
        },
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
        path: '/catat/scan',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const ScanReceiptScreen(),
        ),
      ),
      GoRoute(
        path: '/catat/konfirmasi',
        pageBuilder: (context, state) {
          final ocrResult =
              state.extra is ReceiptOcrResult ? state.extra as ReceiptOcrResult : null;
          return BussnMotion.buildPage(
            key: state.pageKey,
            child: ReceiptConfirmScreen(ocrResult: ocrResult),
          );
        },
      ),
      GoRoute(
        path: '/catat/penjualan',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const QuickSaleScreen(),
        ),
      ),
      GoRoute(
        path: '/catat/pengeluaran',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const ManualExpenseScreen(),
        ),
      ),
      GoRoute(
        path: '/catat/rekap',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const DailyRecapScreen(),
        ),
      ),
      GoRoute(
        path: '/catat/csv',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const CsvImportScreen(),
        ),
      ),
      GoRoute(
        path: '/transaksi',
        pageBuilder: (context, state) {
          final bulk = state.uri.queryParameters['tagMassal'] == '1';
          return BussnMotion.buildPage(
            key: state.pageKey,
            child: TransactionsScreen(initialBulkMode: bulk),
          );
        },
      ),
      GoRoute(
        path: '/katalog',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const CatalogScreen(),
        ),
        routes: [
          GoRoute(
            path: 'form',
            pageBuilder: (context, state) {
              final productId = state.uri.queryParameters['id'];
              return BussnMotion.buildPage(
                key: state.pageKey,
                child: ProductFormScreen(productId: productId),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/stok',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const StockScreen(),
        ),
      ),
      GoRoute(
        path: '/laporan',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const ReportsScreen(),
        ),
        routes: [
          GoRoute(
            path: 'pdf',
            pageBuilder: (context, state) {
              final periodId =
                  state.uri.queryParameters['periode'] ?? 'des2026';
              return BussnMotion.buildPage(
                key: state.pageKey,
                child: ReportPdfPreviewScreen(periodId: periodId),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/diagnosis',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const DiagnosisScreen(),
        ),
      ),
      GoRoute(
        path: '/action-plan',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const ActionPlanScreen(),
        ),
      ),
      GoRoute(
        path: '/growth',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const GrowthScreen(),
        ),
      ),
      GoRoute(
        path: '/chat',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const ChatScreen(),
        ),
      ),
      GoRoute(
        path: '/profil',
        pageBuilder: (context, state) => BussnMotion.buildPage(
          key: state.pageKey,
          child: const ProfileScreen(),
        ),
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
