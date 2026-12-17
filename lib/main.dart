import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env_config.dart';
import 'core/constants/app_constants.dart';
import 'core/database/sqlite_helper.dart';
import 'core/theme/app_theme.dart';
import 'features/auth_profile/data/auth_repository.dart';
import 'features/auth_profile/providers/auth_provider.dart';
import 'features/auth_profile/screens/login_screen.dart';
import 'features/auth_profile/screens/profile_about_screen.dart';
import 'features/auth_profile/screens/register_screen.dart';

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
        // Provider fitur dari masing-masing anggota (budget_tracker,
        // warung_catalog, warung_submit, review_curator) didaftarkan di sini
        // sesuai progres pengerjaan TASK-04 s.d. TASK-15.
        ...featureProviders,
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routes: <String, WidgetBuilder>{
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/profile': (_) => const ProfileAboutScreen(),
        },
        home: _AuthGate(startupError: startupError),
      ),
    );
  }
}

/// Penjaga sesi awal: apabila sesi Supabase sudah aktif (`currentSession != null`),
/// profil dimuat lewat [AuthProvider] dan halaman awal langsung diarahkan ke
/// [ProfileAboutScreen] (sementara untuk pengujian modul Anggota 1); bila belum,
/// menampilkan [LoginScreen].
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

    return const ProfileAboutScreen();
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
