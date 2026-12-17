import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_repository.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';

/// Data statis anggota tim pengembang untuk kartu "Tentang Aplikasi (About)".
class _DeveloperMemberInfo {
  const _DeveloperMemberInfo({
    required this.memberLabel,
    required this.fullName,
    required this.nim,
    required this.moduleName,
    required this.screens,
  });

  final String memberLabel;
  final String fullName;
  final String nim;
  final String moduleName;
  final List<String> screens;
}

/// Screen 3 (`TASK-03`): Halaman Profil Pengguna & Tentang Aplikasi (About 5 NIM).
///
/// Mematuhi pola `Screen -> Provider -> Repository` (tanpa akses langsung ke
/// Supabase/SQLite) dan menerapkan Design System "Playful Street Food".
class ProfileAboutScreen extends StatefulWidget {
  const ProfileAboutScreen({super.key});

  @override
  State<ProfileAboutScreen> createState() => _ProfileAboutScreenState();
}

class _ProfileAboutScreenState extends State<ProfileAboutScreen> {
  static const List<_DeveloperMemberInfo> _teamMembers = <_DeveloperMemberInfo>[
    _DeveloperMemberInfo(
      memberLabel: 'Anggota 1 (Ketua)',
      fullName: 'Kadek Adi Saputra',
      nim: '2415051005',
      moduleName: 'auth_profile',
      screens: <String>[
        'Screen 1: Login (TASK-01)',
        'Screen 2: Register — Lokasi Kos & Role (TASK-02)',
        'Screen 3: Profil & About 5 NIM (TASK-03)',
      ],
    ),
    _DeveloperMemberInfo(
      memberLabel: 'Anggota 2',
      fullName: 'I Ketut Darmawan Wirakusuma',
      nim: '2415051021',
      moduleName: 'budget_tracker',
      screens: <String>[
        'Screen 4: Kalkulator Saldo Harian / Smart Budget Matcher (TASK-04)',
        'Screen 5: Catat Pengeluaran Makan Harian — SQLite (TASK-05)',
        'Screen 6: Riwayat & Rekap Saldo Harian (TASK-06)',
      ],
    ),
    _DeveloperMemberInfo(
      memberLabel: 'Anggota 3',
      fullName: 'Gede Krisna Adi Pramana',
      nim: '2415051036',
      moduleName: 'warung_catalog',
      screens: <String>[
        'Screen 7: Beranda & Eksplorasi Warung (TASK-07)',
        'Screen 8: Filter Ketat Berlapis (TASK-08)',
        'Screen 9: Detail Warung, Menu & Rata-rata Rating (TASK-09)',
      ],
    ),
    _DeveloperMemberInfo(
      memberLabel: 'Anggota 4',
      fullName: 'Made Dwi Sulaksana',
      nim: '2415051047',
      moduleName: 'warung_submit',
      screens: <String>[
        'Screen 10: Form Tambah Warung & Foto Kamera (TASK-10)',
        'Screen 11: Pemilih Titik GPS & Patokan Alamat Kos (TASK-11)',
        'Screen 12: Draft Warung Offline — SQLite & Status Pengajuan (TASK-12)',
      ],
    ),
    _DeveloperMemberInfo(
      memberLabel: 'Anggota 5',
      fullName: 'Made Darma Krisaryawan',
      nim: '2415051081',
      moduleName: 'review_curator',
      screens: <String>[
        'Screen 13: Form Tulis Review Anak Kos — Skor 1-10 & Ukuran Porsi (TASK-13)',
        'Screen 14: Daftar Ulasan Warung (TASK-14)',
        'Screen 15: Dashboard Moderasi Kurator — RLS (TASK-15)',
      ],
    ),
  ];

  final GlobalKey<FormState> _editFormKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();

  bool _isEditing = false;
  String? _selectedKosArea;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final authProvider = context.read<AuthProvider>();
      if (authProvider.isAuthenticated &&
          authProvider.currentProfile == null &&
          !authProvider.isLoading &&
          !authProvider.isInitializing) {
        authProvider.loadCurrentProfile();
      }
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    super.dispose();
  }

  void _startEditing(UserProfile profile) {
    context.read<AuthProvider>().clearError();
    final matchedArea = AppConstants.kosAreas.contains(profile.kosArea)
        ? profile.kosArea
        : (AppConstants.kosAreas.isNotEmpty
              ? AppConstants.kosAreas.first
              : null);
    setState(() {
      _fullNameController.text = profile.fullName;
      _selectedKosArea = matchedArea;
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    FocusScope.of(context).unfocus();
    context.read<AuthProvider>().clearError();
    setState(() {
      _isEditing = false;
    });
  }

  String? _validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap tidak boleh kosong.';
    }
    if (trimmed.length < 3) {
      return 'Nama lengkap minimal 3 karakter.';
    }
    return null;
  }

  String? _validateKosArea(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Pilih lokasi kos terlebih dahulu.';
    }
    return null;
  }

  Future<void> _handleSaveProfile() async {
    FocusScope.of(context).unfocus();
    final formState = _editFormKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final selectedKos = _selectedKosArea;
    if (selectedKos == null || selectedKos.trim().isEmpty) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final isSuccess = await authProvider.updateProfile(
      fullName: _fullNameController.text.trim(),
      kosArea: selectedKos,
    );

    if (!mounted) {
      return;
    }

    if (isSuccess) {
      setState(() {
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.accentColor,
          content: Text('Profil berhasil diperbarui.'),
        ),
      );
    }
  }

  Future<void> _confirmAndLogout() async {
    FocusScope.of(context).unfocus();
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final dialogTextTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppTheme.cardColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          ),
          title: Row(
            children: <Widget>[
              const Icon(
                Icons.logout_rounded,
                color: AppTheme.secondaryColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Konfirmasi Logout',
                  style: dialogTextTheme.titleMedium,
                ),
              ),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari akun ${AppConstants.appName}?',
            style: dialogTextTheme.bodyMedium,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textPrimaryColor,
              ),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                foregroundColor: AppTheme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
              ),
              child: const Text('Ya, Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final isSuccess = await authProvider.signOut();

    if (!mounted) {
      return;
    }

    if (!isSuccess) {
      final err =
          authProvider.errorMessage ?? 'Gagal keluar dari sesi. Coba lagi.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.secondaryColor,
          content: Text(err),
        ),
      );
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authProvider = context.watch<AuthProvider>();
    final profile = authProvider.currentProfile;
    final isBusy = authProvider.isLoading || authProvider.isInitializing;
    final errorMessage = authProvider.errorMessage;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Profil & Tentang Aplikasi'),
        actions: <Widget>[
          IconButton(
            onPressed: isBusy
                ? null
                : () => context.read<AuthProvider>().loadCurrentProfile(),
            tooltip: 'Muat Ulang Profil',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (errorMessage != null && errorMessage.isNotEmpty) ...<Widget>[
                    _buildErrorBanner(
                      textTheme: textTheme,
                      message: errorMessage,
                      isBusy: isBusy,
                      onRetry: () =>
                          context.read<AuthProvider>().loadCurrentProfile(),
                      onDismiss: authProvider.clearError,
                    ),
                    const SizedBox(height: 16),
                  ],
                  _buildUserProfileCard(
                    textTheme: textTheme,
                    authProvider: authProvider,
                    profile: profile,
                    isBusy: isBusy,
                  ),
                  const SizedBox(height: 18),
                  _buildAboutAppCard(textTheme),
                  const SizedBox(height: 22),
                  _buildLogoutButton(
                    textTheme: textTheme,
                    isBusy: isBusy,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserProfileCard({
    required TextTheme textTheme,
    required AuthProvider authProvider,
    required UserProfile? profile,
    required bool isBusy,
  }) {
    if (isBusy && profile == null) {
      return Card(
        color: AppTheme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          child: Column(
            children: <Widget>[
              const CircularProgressIndicator(color: AppTheme.primaryColor),
              const SizedBox(height: 16),
              Text(
                'Memuat profil pengguna...',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (profile == null) {
      final sessionEmail = authProvider.currentUserEmail ?? '';
      return Card(
        color: AppTheme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.person_off_outlined,
                  size: 34,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Profil Belum Tersedia',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                sessionEmail.isNotEmpty
                    ? 'Sesi aktif untuk $sessionEmail, namun baris profil belum sinkron dari server.'
                    : 'Data profil pengguna belum ditemukan atau belum tersinkronisasi.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.75),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => context.read<AuthProvider>().loadCurrentProfile(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Muat Ulang Profil'),
              ),
            ],
          ),
        ),
      );
    }

    final isKurator = authProvider.isKurator;
    final badgeLabel = isKurator ? 'Kurator' : 'Anak Kos (Ngekos)';
    final badgeColor = isKurator
        ? AppTheme.primaryColor
        : AppTheme.accentColor;
    final badgeIcon = isKurator
        ? Icons.verified_user_rounded
        : Icons.home_work_outlined;

    final resolvedEmail = profile.email.trim().isNotEmpty
        ? profile.email.trim()
        : (authProvider.currentUserEmail ?? '-');
    final resolvedKos = profile.kosArea.trim().isNotEmpty
        ? profile.kosArea.trim()
        : 'Belum diatur';
    final resolvedName = profile.fullName.trim().isNotEmpty
        ? profile.fullName.trim()
        : 'Pengguna Warung Kere Hore';

    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.account_circle_outlined,
                    size: 38,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        resolvedName,
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: badgeColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  badgeIcon,
                                  size: 16,
                                  color: badgeColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  badgeLabel,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: badgeColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!_isEditing)
                  IconButton(
                    onPressed: isBusy ? null : () => _startEditing(profile),
                    tooltip: 'Ubah Nama & Lokasi Kos',
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppTheme.primaryColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (_isEditing)
              _buildEditProfileForm(
                textTheme: textTheme,
                isBusy: isBusy,
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
                ),
                child: Column(
                  children: <Widget>[
                    _buildProfileInfoRow(
                      textTheme: textTheme,
                      icon: Icons.person_outline_rounded,
                      label: 'Nama Lengkap',
                      value: resolvedName,
                    ),
                    const Divider(height: 20),
                    _buildProfileInfoRow(
                      textTheme: textTheme,
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: resolvedEmail,
                    ),
                    const Divider(height: 20),
                    _buildProfileInfoRow(
                      textTheme: textTheme,
                      icon: Icons.location_on_outlined,
                      label: 'Lokasi Kos',
                      value: '$resolvedKos, Singaraja',
                    ),
                    if (profile.hasDisplayableNim) ...<Widget>[
                      const Divider(height: 20),
                      _buildProfileInfoRow(
                        textTheme: textTheme,
                        icon: Icons.badge_outlined,
                        label: 'NIM',
                        value: profile.nim.trim(),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileInfoRow({
    required TextTheme textTheme,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          icon,
          size: 20,
          color: AppTheme.primaryColor,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppTheme.textPrimaryColor.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditProfileForm({
    required TextTheme textTheme,
    required bool isBusy,
  }) {
    return Form(
      key: _editFormKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Ubah Profil Penghuni Kos',
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _fullNameController,
            enabled: !isBusy,
            textCapitalization: TextCapitalization.words,
            validator: _validateFullName,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedKosArea,
            isExpanded: true,
            dropdownColor: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            decoration: const InputDecoration(
              labelText: 'Lokasi Kos (Singaraja)',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: AppConstants.kosAreas
                .map(
                  (String area) => DropdownMenuItem<String>(
                    value: area,
                    child: Text(area, style: textTheme.bodyMedium),
                  ),
                )
                .toList(),
            onChanged: isBusy
                ? null
                : (String? newValue) {
                    setState(() {
                      _selectedKosArea = newValue;
                    });
                  },
            validator: _validateKosArea,
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: isBusy ? null : _cancelEditing,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimaryColor,
                    side: BorderSide(
                      color: AppTheme.textPrimaryColor.withValues(alpha: 0.25),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.defaultRadius,
                      ),
                    ),
                  ),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isBusy ? null : _handleSaveProfile,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.cardColor,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(isBusy ? 'Menyimpan...' : 'Simpan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutAppCard(TextTheme textTheme) {
    return Card(
      color: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.restaurant_menu_rounded,
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Tentang Aplikasi (About)',
                        style: textTheme.titleLarge,
                      ),
                      Text(
                        AppConstants.appName,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppTheme.textPrimaryColor.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.palette_outlined,
                        size: 18,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppConstants.appThemeTitle,
                          style: textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.campaign_outlined,
                        size: 18,
                        color: AppTheme.accentColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '"${AppConstants.appSlogan}"',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppTheme.accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Tim Pengembang — 5 Mahasiswa Undiksha (15 Screen Aktif)',
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Proyek UAS Pengembangan Aplikasi Mobile — Teknik Informatika Undiksha',
              style: textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimaryColor.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 12),
            ..._teamMembers.map(
              (_DeveloperMemberInfo member) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildTeamMemberTile(
                  textTheme: textTheme,
                  member: member,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamMemberTile({
    required TextTheme textTheme,
    required _DeveloperMemberInfo member,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
        border: Border.all(
          color: AppTheme.textPrimaryColor.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.school_outlined,
                size: 20,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      member.fullName,
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${member.memberLabel} • Modul ${member.moduleName}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppTheme.textPrimaryColor.withValues(
                          alpha: 0.68,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'NIM ${member.nim}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppTheme.accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...member.screens.map(
            (String screenTitle) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: AppTheme.accentColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      screenTitle,
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton({
    required TextTheme textTheme,
    required bool isBusy,
  }) {
    return SizedBox(
      height: 52,
      child: ElevatedButton.icon(
        onPressed: isBusy ? null : _confirmAndLogout,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.secondaryColor,
          foregroundColor: AppTheme.cardColor,
          disabledBackgroundColor: AppTheme.secondaryColor.withValues(
            alpha: 0.55,
          ),
          disabledForegroundColor: AppTheme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.defaultRadius),
          ),
        ),
        icon: isBusy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.cardColor,
                ),
              )
            : const Icon(Icons.logout_rounded),
        label: Text(
          isBusy ? 'Memproses...' : 'Logout dari Akun',
          style: textTheme.labelLarge?.copyWith(
            color: AppTheme.cardColor,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner({
    required TextTheme textTheme,
    required String message,
    required bool isBusy,
    required VoidCallback onRetry,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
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
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: isBusy ? null : onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.secondaryColor,
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ),
        ],
      ),
    );
  }
}
