import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/env_config.dart';
import 'core/constants/app_constants.dart';
import 'core/database/sqlite_helper.dart';
import 'core/theme/app_theme.dart';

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
        // Provider fitur dari masing-masing anggota (auth_profile,
        // budget_tracker, warung_catalog, warung_submit, review_curator)
        // didaftarkan di sini sesuai progres pengerjaan TASK-01 s.d. TASK-15.
        ...featureProviders,
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: _FoundationSplashView(startupError: startupError),
      ),
    );
  }
}

/// Tampilan splash/fondasi awal sebelum screen fitur (`TASK-01` s.d. `TASK-15`)
/// diintegrasikan.
class _FoundationSplashView extends StatelessWidget {
  const _FoundationSplashView({this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasError = startupError != null && startupError!.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Center(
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
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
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
                    color: theme.colorScheme.primary,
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
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
