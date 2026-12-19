import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/main_navigation_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'register_screen.dart';

/// Screen 1 (`TASK-01`): Halaman Login aplikasi Warung Kere Hore.
///
/// Mematuhi pola `Screen -> Provider -> Repository` (tanpa akses langsung ke
/// Supabase/SQLite) dan menerapkan Design System "Playful Street Food".
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onNavigateToRegister,
  });

  /// Callback opsional untuk berpindah ke `RegisterScreen` (`TASK-02`).
  /// Bila tidak diisi, navigasi menggunakan named route `'/register'`.
  final VoidCallback? onNavigateToRegister;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _hasSubmittedOnce = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Masukkan format email yang valid (contoh: nama@email.com).';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.trim().isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    if (raw.length < 6) {
      return 'Kata sandi minimal 6 karakter.';
    }
    return null;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasSubmittedOnce = true;
    });

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final isSuccess = await authProvider.signIn(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (isSuccess) {
      final profileName = authProvider.currentProfile?.fullName.trim() ?? '';
      final greeting = profileName.isNotEmpty
          ? 'Selamat datang kembali, $profileName!'
          : 'Berhasil masuk ke ${AppConstants.appName}!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.accentColor,
          content: Text(greeting),
        ),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const MainNavigationShell(),
        ),
        (Route<dynamic> route) => false,
      );
    }
  }

  void _handleNavigateToRegister() {
    FocusScope.of(context).unfocus();
    context.read<AuthProvider>().clearError();

    if (widget.onNavigateToRegister != null) {
      widget.onNavigateToRegister!();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final authProvider = context.watch<AuthProvider>();
    final isLoading = authProvider.isLoading;
    final errorMessage = authProvider.errorMessage;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeader(textTheme),
                  const SizedBox(height: 20),
                  if (!authProvider.isAuthenticated)
                    _buildEmptySessionBanner(textTheme),
                  const SizedBox(height: 16),
                  Card(
                    color: AppTheme.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        autovalidateMode: _hasSubmittedOnce
                            ? AutovalidateMode.onUserInteraction
                            : AutovalidateMode.disabled,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              'Masuk ke Akunmu',
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Cari warung murah terverifikasi & jaga saldo makan harianmu.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textPrimaryColor.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            if (errorMessage != null &&
                                errorMessage.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 16),
                              _buildErrorBanner(
                                textTheme: textTheme,
                                message: errorMessage,
                                onDismiss: authProvider.clearError,
                              ),
                            ],
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _emailController,
                              enabled: !isLoading,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              onChanged: (_) {
                                if (errorMessage != null) {
                                  authProvider.clearError();
                                }
                              },
                              validator: _validateEmail,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'contoh@email.com',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              enabled: !isLoading,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onChanged: (_) {
                                if (errorMessage != null) {
                                  authProvider.clearError();
                                }
                              },
                              onFieldSubmitted: (_) {
                                if (!isLoading) {
                                  _handleLogin();
                                }
                              },
                              validator: _validatePassword,
                              decoration: InputDecoration(
                                labelText: 'Kata Sandi',
                                hintText: 'Minimal 6 karakter',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: isLoading
                                      ? null
                                      : () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan kata sandi'
                                      : 'Sembunyikan kata sandi',
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  foregroundColor: AppTheme.cardColor,
                                  disabledBackgroundColor: AppTheme.primaryColor
                                      .withValues(alpha: 0.6),
                                  disabledForegroundColor: AppTheme.cardColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.defaultRadius,
                                    ),
                                  ),
                                ),
                                child: isLoading
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: AppTheme.cardColor,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Sedang Masuk...',
                                            style: textTheme.labelLarge
                                                ?.copyWith(
                                                  color: AppTheme.cardColor,
                                                ),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          const Icon(Icons.login_rounded),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Masuk',
                                            style: textTheme.labelLarge
                                                ?.copyWith(
                                                  color: AppTheme.cardColor,
                                                ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: AppTheme.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            'Belum punya akun anak kos?',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: isLoading
                                  ? null
                                  : _handleNavigateToRegister,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryColor,
                                side: const BorderSide(
                                  color: AppTheme.primaryColor,
                                  width: 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.defaultRadius,
                                  ),
                                ),
                              ),
                              icon: const Icon(
                                Icons.person_add_alt_1_rounded,
                              ),
                              label: Text(
                                'Daftar Akun Baru',
                                style: textTheme.labelLarge?.copyWith(
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    return Column(
      children: <Widget>[
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(
            Icons.restaurant_menu_rounded,
            size: 44,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          AppConstants.appName,
          style: textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          ),
          child: Text(
            AppConstants.appSlogan,
            style: textTheme.titleSmall?.copyWith(
              color: AppTheme.textPrimaryColor,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySessionBanner(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        border: Border.all(
          color: AppTheme.accentColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            color: AppTheme.accentColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Belum ada sesi aktif. Silakan masuk sebagai Anak Kos (Ngekos) atau Kurator.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner({
    required TextTheme textTheme,
    required String message,
    required VoidCallback onDismiss,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.secondaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        border: Border.all(
          color: AppTheme.secondaryColor.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: AppTheme.secondaryColor,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.secondaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onDismiss,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: AppTheme.secondaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
