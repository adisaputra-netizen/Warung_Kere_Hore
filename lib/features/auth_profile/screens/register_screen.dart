import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/main_navigation_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';

/// Screen 2 (`TASK-02`): Halaman Registrasi Akun Baru (Lokasi Kos & Peran).
///
/// Mematuhi pola `Screen -> Provider -> Repository` (tanpa akses langsung ke
/// Supabase/SQLite) dan menerapkan Design System "Playful Street Food".
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const String _roleNgekos = AppConstants.roleNgekos;

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String? _selectedKosArea;
  String _selectedRole = _roleNgekos;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _hasSubmittedOnce = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    if (trimmed.length < 3) {
      return 'Nama lengkap minimal 3 karakter.';
    }
    return null;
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
      return 'Password wajib diisi.';
    }
    if (raw.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final raw = value ?? '';
    if (raw.trim().isEmpty) {
      return 'Konfirmasi password wajib diisi.';
    }
    if (raw != _passwordController.text) {
      return 'Konfirmasi password harus sama persis dengan password.';
    }
    return null;
  }

  String? _validateKosArea(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Silakan pilih lokasi tempat tinggal/kos.';
    }
    return null;
  }

  void _clearAuthErrorIfNeeded(AuthProvider authProvider) {
    if (authProvider.errorMessage != null) {
      authProvider.clearError();
    }
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasSubmittedOnce = true;
    });

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final selectedKosArea = _selectedKosArea;
    if (selectedKosArea == null || selectedKosArea.trim().isEmpty) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final fullName = _fullNameController.text.trim();

    final isSuccess = await authProvider.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      fullName: fullName,
      kosArea: selectedKosArea,
      role: _selectedRole,
    );

    if (!mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    if (!isSuccess) {
      final errMsg =
          authProvider.errorMessage ??
          'Pendaftaran gagal diproses. Silakan periksa kembali data Anda.';
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.secondaryColor,
          content: Text(errMsg),
        ),
      );
      return;
    }

    if (authProvider.isAuthenticated) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.accentColor,
          content: Text(
            'Registrasi berhasil! Selamat datang di ${AppConstants.appName}, $fullName!',
          ),
        ),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const MainNavigationShell(),
        ),
        (Route<dynamic> route) => false,
      );
      return;
    }

    messenger.showSnackBar(
      const SnackBar(
        backgroundColor: AppTheme.accentColor,
        content: Text(
          'Akun berhasil didaftarkan! Silakan masuk menggunakan email dan password Anda.',
        ),
      ),
    );

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
      (Route<dynamic> route) => false,
    );
  }

  void _handleBackToLogin() {
    FocusScope.of(context).unfocus();
    context.read<AuthProvider>().clearError();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authProvider = context.watch<AuthProvider>();
    final isLoading = authProvider.isLoading;
    final errorMessage = authProvider.errorMessage;
    final kosAreas = AppConstants.kosAreas;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        leading: IconButton(
          onPressed: isLoading ? null : _handleBackToLogin,
          tooltip: 'Kembali ke Login',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Daftar Akun Baru'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeaderBanner(textTheme),
                  const SizedBox(height: 16),
                  Card(
                    color: AppTheme.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        autovalidateMode: _hasSubmittedOnce
                            ? AutovalidateMode.onUserInteraction
                            : AutovalidateMode.disabled,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              'Identitas Penghuni Kos',
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Lengkapi data diri, kawasan kos di Singaraja, dan pilih peran akunmu.',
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
                              controller: _fullNameController,
                              enabled: !isLoading,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) =>
                                  _clearAuthErrorIfNeeded(authProvider),
                              validator: _validateFullName,
                              decoration: const InputDecoration(
                                labelText: 'Nama Lengkap',
                                hintText: 'Contoh: Kadek Adi Saputra',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _emailController,
                              enabled: !isLoading,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              onChanged: (_) =>
                                  _clearAuthErrorIfNeeded(authProvider),
                              validator: _validateEmail,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'contoh@email.com',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              enabled: !isLoading,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) {
                                _clearAuthErrorIfNeeded(authProvider);
                                if (_hasSubmittedOnce &&
                                    _confirmPasswordController
                                        .text
                                        .isNotEmpty) {
                                  _formKey.currentState?.validate();
                                }
                              },
                              validator: _validatePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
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
                                      ? 'Tampilkan password'
                                      : 'Sembunyikan password',
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _confirmPasswordController,
                              enabled: !isLoading,
                              obscureText: _obscureConfirmPassword,
                              textInputAction: TextInputAction.done,
                              onChanged: (_) =>
                                  _clearAuthErrorIfNeeded(authProvider),
                              validator: _validateConfirmPassword,
                              decoration: InputDecoration(
                                labelText: 'Konfirmasi Password',
                                hintText: 'Ketik ulang password yang sama',
                                prefixIcon: const Icon(
                                  Icons.verified_user_outlined,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: isLoading
                                      ? null
                                      : () {
                                          setState(() {
                                            _obscureConfirmPassword =
                                                !_obscureConfirmPassword;
                                          });
                                        },
                                  tooltip: _obscureConfirmPassword
                                      ? 'Tampilkan konfirmasi password'
                                      : 'Sembunyikan konfirmasi password',
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Lokasi Tempat Tinggal / Kos (Singaraja)',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            if (kosAreas.isEmpty)
                              _buildEmptyKosAreasNotice(textTheme)
                            else ...<Widget>[
                              DropdownButtonFormField<String>(
                                initialValue: _selectedKosArea,
                                isExpanded: true,
                                dropdownColor: AppTheme.cardColor,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.defaultRadius,
                                ),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Pilih kawasan kosmu',
                                  prefixIcon: Icon(Icons.location_on_outlined),
                                ),
                                items: kosAreas
                                    .map(
                                      (String area) => DropdownMenuItem<String>(
                                        value: area,
                                        child: Text(
                                          area,
                                          style: textTheme.bodyMedium,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: isLoading
                                    ? null
                                    : (String? newValue) {
                                        _clearAuthErrorIfNeeded(authProvider);
                                        setState(() {
                                          _selectedKosArea = newValue;
                                        });
                                      },
                                validator: _validateKosArea,
                              ),
                              if (_selectedKosArea == null) ...<Widget>[
                                const SizedBox(height: 8),
                                _buildUnselectedKosHint(textTheme),
                              ],
                            ],
                            const SizedBox(height: 20),
                            Text(
                              'Pilih Peran Akun',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Pahami perbedaan fungsi kedua peran sebelum mendaftar:',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppTheme.textPrimaryColor.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildRoleOptionCard(
                              textTheme: textTheme,
                              roleValue: _roleNgekos,
                              title: 'Anak Kos / Ngekos (ngekos)',
                              description:
                                  'Mencari warung murah terverifikasi, menghitung batas makan harian (Smart Budget), mengajukan temuan warung baru, serta menulis review skor 1–10 & ukuran porsi.',
                              icon: Icons.home_work_outlined,
                              badgeColor: AppTheme.accentColor,
                              isEnabled: !isLoading,
                              authProvider: authProvider,
                            ),
                            const SizedBox(height: 10),
                            _buildRoleOptionCard(
                              textTheme: textTheme,
                              roleValue: AppConstants.roleKurator,
                              title: 'Kurator (kurator)',
                              description:
                                  'Memiliki akses fitur Anak Kos ditambah Dashboard Moderasi untuk memverifikasi status Halal/Non-Halal, kewajaran harga, dan menyetujui/menolak warung baru.',
                              icon: Icons.admin_panel_settings_outlined,
                              badgeColor: AppTheme.secondaryColor,
                              isEnabled: !isLoading,
                              authProvider: authProvider,
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed:
                                    (isLoading || kosAreas.isEmpty)
                                        ? null
                                        : _handleRegister,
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
                                            'Mendaftarkan Akun...',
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
                                          const Icon(
                                            Icons.how_to_reg_rounded,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Daftar Sekarang',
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
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            'Sudah punya akun?',
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(width: 6),
                          TextButton.icon(
                            onPressed: isLoading ? null : _handleBackToLogin,
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryColor,
                            ),
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: Text(
                              'Masuk di sini',
                              style: textTheme.labelLarge?.copyWith(
                                color: AppTheme.primaryColor,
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

  Widget _buildHeaderBanner(TextTheme textTheme) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                size: 30,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    AppConstants.appName,
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppConstants.appSlogan,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyKosAreasNotice(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.location_off_outlined,
            color: AppTheme.secondaryColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Daftar referensi kawasan kos belum tersedia saat ini.',
              style: textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnselectedKosHint(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.accentColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Belum ada kawasan dipilih. Pilih area kos terdekatmu di Singaraja.',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleOptionCard({
    required TextTheme textTheme,
    required String roleValue,
    required String title,
    required String description,
    required IconData icon,
    required Color badgeColor,
    required bool isEnabled,
    required AuthProvider authProvider,
  }) {
    final isSelected = _selectedRole == roleValue;

    return InkWell(
      onTap: isEnabled
          ? () {
              _clearAuthErrorIfNeeded(authProvider);
              setState(() {
                _selectedRole = roleValue;
              });
            }
          : null,
      borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : AppTheme.backgroundColor.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryColor
                : AppTheme.textPrimaryColor.withValues(alpha: 0.16),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: badgeColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title,
                          style: textTheme.titleSmall?.copyWith(
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                      ),
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: isSelected
                            ? AppTheme.primaryColor
                            : AppTheme.textPrimaryColor.withValues(alpha: 0.35),
                        size: 22,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
