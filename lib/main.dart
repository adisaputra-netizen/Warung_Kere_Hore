import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env_config.dart';
import 'core/constants/app_constants.dart';
import 'core/database/sqlite_helper.dart';
import 'core/navigation/main_navigation_shell.dart';
import 'core/theme/app_theme.dart';
import 'features/auth_profile/data/auth_repository.dart';
import 'features/auth_profile/providers/auth_provider.dart';
import 'features/auth_profile/screens/login_screen.dart';
import 'features/auth_profile/screens/profile_about_screen.dart';
import 'features/auth_profile/screens/register_screen.dart';
import 'features/budget_tracker/data/budget_repository.dart';
import 'features/budget_tracker/providers/budget_provider.dart';
import 'features/budget_tracker/screens/add_expense_screen.dart';
import 'features/budget_tracker/screens/budget_calculator_screen.dart';
import 'features/budget_tracker/screens/budget_history_screen.dart';
import 'features/review_curator/data/review_curator_repository.dart';
import 'features/review_curator/providers/review_curator_provider.dart';
import 'features/review_curator/screens/curator_moderation_screen.dart';
import 'features/review_curator/screens/warung_reviews_screen.dart';
import 'features/review_curator/screens/write_review_screen.dart';
import 'features/warung_catalog/data/warung_catalog_repository.dart';
import 'features/warung_catalog/providers/warung_catalog_provider.dart';
import 'features/warung_catalog/screens/warung_detail_screen.dart';
import 'features/warung_catalog/screens/warung_filter_screen.dart';
import 'features/warung_catalog/screens/warung_home_screen.dart';
import 'features/warung_submit/data/warung_submit_repository.dart';
import 'features/warung_submit/providers/warung_submit_provider.dart';
import 'features/warung_submit/screens/location_picker_screen.dart';
import 'features/warung_submit/screens/warung_draft_status_screen.dart';
import 'features/warung_submit/screens/warung_form_screen.dart';

/// Alias kompatibilitas untuk pengujian bawaan Flutter.
typedef MyApp = WarungKereHoreApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? startupError;
  try {
    EnvConfig.validate();
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabaseAnonKey,
    );
  } catch (error) {
    startupError = error.toString();
  }

  runApp(WarungKereHoreApp(startupError: startupError));
}

/// Root widget aplikasi Warung Kere Hore dengan pembungkus [MultiProvider].
class WarungKereHoreApp extends StatelessWidget {
  const WarungKereHoreApp({
    super.key,
    this.startupError,
    this.featureProviders = const <SingleChildWidget>[],
  });

  /// Pesan kesalahan inisialisasi awal apabila `--dart-define` belum lengkap.
  final String? startupError;

  /// Daftar provider fitur tambahan (untuk registrasi bertahap atau pengujian).
  final List<SingleChildWidget> featureProviders;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        Provider<SqliteHelper>.value(value: SqliteHelper.instance),
        Provider<AuthRepository>(create: (_) => AuthRepository()),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            repository: context.read<AuthRepository>(),
            autoInitialize: startupError == null,
          ),
        ),
        Provider<BudgetRepository>(
          create: (context) {
            final authProvider = context.read<AuthProvider>();
            return LocalBudgetRepository(
              sqliteHelper: context.read<SqliteHelper>(),
              activeUserIdResolver: () => authProvider.currentUserId,
            );
          },
        ),
        ChangeNotifierProvider<BudgetProvider>(
          create: (context) => BudgetProvider(
            context.read<BudgetRepository>(),
            initialUserId: context.read<AuthProvider>().currentUserId,
          ),
        ),
        Provider<WarungCatalogRepository>(
          create: (_) => SupabaseWarungCatalogRepository(),
        ),
        ChangeNotifierProvider<WarungCatalogProvider>(
          create: (context) => WarungCatalogProvider(
            repository: context.read<WarungCatalogRepository>(),
          ),
        ),
        Provider<WarungSubmitRepository>(
          create: (_) => SupabaseWarungSubmitRepository(),
        ),
        ChangeNotifierProvider<WarungSubmitProvider>(
          create: (context) => WarungSubmitProvider(
            repository: context.read<WarungSubmitRepository>(),
          ),
        ),
        Provider<ReviewCuratorRepository>(
          create: (_) => SupabaseReviewCuratorRepository(),
        ),
        ChangeNotifierProvider<ReviewCuratorProvider>(
          create: (context) => ReviewCuratorProvider(
            repository: context.read<ReviewCuratorRepository>(),
          ),
        ),
        ...featureProviders,
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routes: <String, WidgetBuilder>{
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/home': (_) => const MainNavigationShell(),
          '/profile': (_) => const ProfileAboutScreen(),
          '/budget-calculator': (_) => const BudgetCalculatorScreen(),
          '/add-expense': (_) => const AddExpenseScreen(),
          '/budget-history': (_) => const BudgetHistoryScreen(),
          '/warung-home': (_) => const WarungHomeScreen(),
          '/warung-form': (_) => const WarungFormScreen(),
          '/location-picker': (_) => const LocationPickerScreen(),
          '/warung-drafts': (_) => const WarungDraftStatusScreen(),
          '/write-review': (_) => const WriteReviewScreen(),
          '/warung-reviews': (_) => const WarungReviewsScreen(),
          '/curator-moderation': (_) => const CuratorModerationScreen(),
        },
        onGenerateRoute: _onGenerateRoute,
        home: _AuthGate(startupError: startupError),
      ),
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/warung-filter':
        final args = settings.arguments;
        int? initialMaxPrice;
        if (args is Map && args['initialMaxPrice'] is num) {
          initialMaxPrice = (args['initialMaxPrice'] as num).toInt();
        } else if (args is int) {
          initialMaxPrice = args;
        }
        return MaterialPageRoute<bool>(
          settings: settings,
          builder: (_) => WarungFilterScreen(initialMaxPrice: initialMaxPrice),
        );
      case '/warung-detail':
        final args = settings.arguments;
        String warungId = '';
        WarungCatalogItem? initialWarung;
        if (args is String) {
          warungId = args;
        } else if (args is Map) {
          warungId = (args['warungId'] ?? '').toString();
          final rawWarung = args['initialWarung'];
          if (rawWarung is WarungCatalogItem) {
            initialWarung = rawWarung;
          }
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => WarungDetailScreen(
            warungId: warungId,
            initialWarung: initialWarung,
            onOpenReviews: (String id, String name) {
              Navigator.of(context).pushNamed(
                '/warung-reviews',
                arguments: <String, dynamic>{
                  'warungId': id,
                  'warungName': name,
                },
              );
            },
            onWriteReview: (String id, String name) {
              Navigator.of(context).pushNamed(
                '/write-review',
                arguments: <String, dynamic>{
                  'warungId': id,
                  'warungName': name,
                },
              );
            },
          ),
        );
      default:
        return null;
    }
  }
}

/// Penjaga sesi awal: apabila sesi Supabase sudah aktif (`currentSession != null`),
/// profil dimuat lewat [AuthProvider] dan halaman awal langsung diarahkan ke
/// [MainNavigationShell]; bila belum, menampilkan [LoginScreen].
class _AuthGate extends StatelessWidget {
  const _AuthGate({this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context) {
    if (startupError != null && startupError!.isNotEmpty) {
      return _FoundationSplashView(startupError: startupError);
    }

    final authProvider = context.watch<AuthProvider>();

    if (authProvider.isInitializing) {
      return const _SessionLoadingView();
    }

    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    return const MainNavigationShell();
  }
}

/// Indikator pemeriksaan sesi tersimpan saat aplikasi baru dibuka.
class _SessionLoadingView extends StatelessWidget {
  const _SessionLoadingView();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(color: AppTheme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Memuat sesi dan profil pengguna...',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tampilan informasi apabila konfigurasi `--dart-define` belum lengkap.
class _FoundationSplashView extends StatelessWidget {
  const _FoundationSplashView({this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasError = startupError != null && startupError!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              color: AppTheme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      hasError
                          ? Icons.warning_amber_rounded
                          : Icons.restaurant_menu_rounded,
                      size: 64,
                      color: hasError
                          ? AppTheme.secondaryColor
                          : AppTheme.primaryColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppConstants.appName,
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppConstants.appSlogan,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppTheme.primaryColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      hasError
                          ? startupError!
                          : 'Fondasi aplikasi siap. Menunggu integrasi screen fitur.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: hasError
                            ? AppTheme.secondaryColor
                            : AppTheme.textPrimaryColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
