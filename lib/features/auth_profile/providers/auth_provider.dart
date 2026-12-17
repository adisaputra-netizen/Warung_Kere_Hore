import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../data/auth_repository.dart';

/// Provider manajemen state autentikasi & profil pengguna aktif (`ChangeNotifier`).
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthRepository? repository,
    bool autoInitialize = true,
  }) : _repository = repository ?? AuthRepository() {
    if (autoInitialize) {
      initializeSession();
    }
  }

  final AuthRepository _repository;

  bool _isLoading = false;
  bool _isInitializing = false;
  String? _errorMessage;
  UserProfile? _currentProfile;

  /// Status pemuatan saat aksi autentikasi (login, register, muat profil, logout).
  bool get isLoading => _isLoading;

  /// Status pemeriksaan sesi awal ketika aplikasi pertama kali dibuka.
  bool get isInitializing => _isInitializing;

  /// Pesan kesalahan ramah pengguna apabila proses terakhir gagal.
  String? get errorMessage => _errorMessage;

  /// Data profil pengguna yang sedang login dari tabel `public.profiles`.
  UserProfile? get currentProfile => _currentProfile;

  /// Bernilai `true` apabila sesi autentikasi pengguna saat ini aktif.
  bool get isAuthenticated =>
      _repository.hasActiveSession || _currentProfile != null;

  /// UUID pengguna aktif (dari profil atau sesi Auth).
  String? get currentUserId =>
      _currentProfile?.id ?? _repository.currentUserId;

  /// Email pengguna aktif (dari profil atau sesi Auth).
  String? get currentUserEmail =>
      _currentProfile?.email.isNotEmpty == true
          ? _currentProfile!.email
          : _repository.currentUserEmail;

  /// Bernilai `true` jika pengguna aktif berperan sebagai `'kurator'`.
  bool get isKurator =>
      (_currentProfile?.role.trim().toLowerCase() == AppConstants.roleKurator);

  /// Label badge peran pengguna aktif (`Anak Kos (Ngekos)` atau `Kurator`).
  String get roleDisplayLabel =>
      _currentProfile?.roleDisplayLabel ??
      (isKurator ? 'Kurator' : 'Anak Kos (Ngekos)');

  /// Kawasan/area kos pengguna aktif di Singaraja.
  String get kosArea => _currentProfile?.kosArea ?? '';

  /// Memeriksa sesi yang tersimpan saat startup dan memuat `UserProfile` aktif.
  Future<void> initializeSession() async {
    if (!_repository.hasActiveSession) {
      _currentProfile = null;
      _isInitializing = false;
      notifyListeners();
      return;
    }

    _isInitializing = true;
    notifyListeners();

    try {
      _currentProfile = await _repository.getCurrentProfile();
    } catch (error) {
      _errorMessage = _extractErrorMessage(error);
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  /// Masuk dengan email dan kata sandi. Mengembalikan `true` jika berhasil.
  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profile = await _repository.signIn(email.trim(), password);
      _currentProfile = profile;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _extractErrorMessage(error);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Mendaftarkan pengguna baru sekaligus menyimpan baris ke `public.profiles`.
  /// Mengembalikan `true` jika pendaftaran berhasil.
  Future<bool> signUp({
    required String email,
    required String password,
    String nim = '-',
    required String fullName,
    required String kosArea,
    String role = 'ngekos',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final normalizedNim = nim.trim().isEmpty ? '-' : nim.trim();
    final normalizedRole = role.trim().isEmpty
        ? 'ngekos'
        : role.trim().toLowerCase();

    try {
      final profile = await _repository.signUp(
        email: email.trim(),
        password: password,
        nim: normalizedNim,
        fullName: fullName.trim(),
        kosArea: kosArea.trim(),
        role: normalizedRole,
      );
      _currentProfile = profile;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _extractErrorMessage(error);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Memuat ulang baris profil pengguna aktif dari `public.profiles`.
  Future<void> loadCurrentProfile() async {
    if (!_repository.hasActiveSession) {
      _currentProfile = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentProfile = await _repository.getCurrentProfile();
    } catch (error) {
      _errorMessage = _extractErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui nama lengkap dan area kos pengguna aktif di `public.profiles`.
  Future<bool> updateProfile({
    required String fullName,
    required String kosArea,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateProfile(
        fullName: fullName.trim(),
        kosArea: kosArea.trim(),
      );
      if (updated != null) {
        _currentProfile = updated;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _extractErrorMessage(error);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Mengakhiri sesi pengguna saat ini.
  Future<bool> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _currentProfile = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _extractErrorMessage(error);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Menghapus pesan error aktif dari state.
  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  String _extractErrorMessage(Object error) {
    if (error is AuthRepositoryException) {
      return error.message;
    }
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw.isNotEmpty
        ? raw
        : 'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.';
  }
}
