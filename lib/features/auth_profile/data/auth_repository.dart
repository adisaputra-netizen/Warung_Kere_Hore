import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';

/// Representasi baris profil pengguna dari tabel `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    this.nim = '-',
    required this.fullName,
    required this.kosArea,
    this.role = 'ngekos',
    this.email = '',
    this.createdAt,
  });

  final String id;
  final String nim;
  final String fullName;
  final String kosArea;
  final String role;
  final String email;
  final DateTime? createdAt;

  /// Bernilai `true` apabila pengguna memiliki peran `'kurator'`.
  bool get isKurator =>
      role.trim().toLowerCase() == AppConstants.roleKurator;

  /// Label tampilan badge peran pengguna (`Anak Kos (Ngekos)` atau `Kurator`).
  String get roleDisplayLabel =>
      isKurator ? 'Kurator' : 'Anak Kos (Ngekos)';

  /// Bernilai `true` hanya bila NIM pengguna terisi dan bukan placeholder `'-'`.
  bool get hasDisplayableNim =>
      nim.trim().isNotEmpty && nim.trim() != '-';

  /// Alias kompatibilitas lokasi kos untuk integrasi lintas modul.
  String get kosLocation => kosArea;

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    String? fallbackEmail,
  }) {
    final rawCreatedAt = json['created_at'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is String && rawCreatedAt.isNotEmpty) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    }

    final rawEmail = json['email'];
    final resolvedEmail =
        (rawEmail is String && rawEmail.trim().isNotEmpty)
            ? rawEmail.trim()
            : (fallbackEmail ?? '');

    final rawNim = (json['nim'] ?? '').toString().trim();
    final rawRole = (json['role'] ?? '').toString().trim();

    return UserProfile(
      id: (json['id'] ?? '').toString(),
      nim: rawNim.isEmpty ? '-' : rawNim,
      fullName: (json['full_name'] ?? '').toString(),
      kosArea: (json['kos_area'] ?? json['kos_location'] ?? '').toString(),
      role: rawRole.isEmpty ? 'ngekos' : rawRole,
      email: resolvedEmail,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'nim': nim,
      'full_name': fullName,
      'kos_area': kosArea,
      'role': role,
    };
  }
}

/// Pengecualian terstruktur dengan pesan Bahasa Indonesia ramah pengguna.
class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak abstrak repository autentikasi & profil pengguna agar mendukung
/// injeksi *fake repository* pada pengujian otomatis.
abstract class AuthRepository {
  factory AuthRepository({SupabaseClient? client}) = SupabaseAuthRepository;

  /// Mengecek apakah sesi autentikasi pengguna saat ini masih aktif.
  bool get hasActiveSession;

  /// Mengembalikan UUID pengguna yang sedang login (atau `null` bila belum).
  String? get currentUserId;

  /// Mengembalikan email pengguna yang sedang login (atau `null` bila belum).
  String? get currentUserEmail;

  /// Masuk menggunakan email dan kata sandi melalui Supabase Auth.
  Future<UserProfile?> signIn(String email, String password);

  /// Mendaftarkan akun pengguna baru sekaligus memastikan baris profil
  /// tersimpan di tabel `public.profiles`.
  Future<UserProfile?> signUp({
    required String email,
    required String password,
    String nim = '-',
    required String fullName,
    required String kosArea,
    String role = 'ngekos',
  });

  /// Mengambil baris profil pengguna yang sedang login dari `public.profiles`.
  Future<UserProfile?> getCurrentProfile();

  /// Memperbarui nama lengkap dan area kos pengguna aktif di `public.profiles`
  /// tanpa mengubah kolom `role`.
  Future<UserProfile?> updateProfile({
    required String fullName,
    required String kosArea,
  });

  /// Mengakhiri sesi pengguna saat ini.
  Future<void> signOut();
}

/// Implementasi konkret [AuthRepository] berbasis Supabase Auth & PostgreSQL.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? client}) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  @override
  bool get hasActiveSession {
    try {
      return _client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  @override
  String? get currentUserId {
    try {
      return _client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  @override
  String? get currentUserEmail {
    try {
      return _client.auth.currentUser?.email;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserProfile?> signIn(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      if (response.user == null && response.session == null) {
        throw const AuthRepositoryException(
          'Gagal masuk. Sesi pengguna tidak berhasil dibuat.',
        );
      }

      return await getCurrentProfile();
    } on AuthRepositoryException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthRepositoryException(_mapAuthErrorMessage(error));
    } on PostgrestException catch (error) {
      throw AuthRepositoryException(_mapPostgrestErrorMessage(error));
    } catch (_) {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke layanan autentikasi. Periksa koneksi internet Anda.',
      );
    }
  }

  @override
  Future<UserProfile?> signUp({
    required String email,
    required String password,
    String nim = '-',
    required String fullName,
    required String kosArea,
    String role = 'ngekos',
  }) async {
    final cleanEmail = email.trim();
    final cleanNim = nim.trim().isEmpty ? '-' : nim.trim();
    final cleanFullName = fullName.trim();
    final cleanKosArea = kosArea.trim();
    final cleanRole = role.trim().isEmpty
        ? AppConstants.roleNgekos
        : role.trim().toLowerCase();

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: <String, dynamic>{
          'nim': cleanNim,
          'full_name': cleanFullName,
          'kos_area': cleanKosArea,
          'role': cleanRole,
        },
      );

      final user = response.user;
      if (user != null) {
        try {
          await _client.from('profiles').upsert(<String, dynamic>{
            'id': user.id,
            'nim': cleanNim,
            'full_name': cleanFullName,
            'kos_area': cleanKosArea,
            'role': cleanRole,
          });
        } on PostgrestException {
          // Jika konfirmasi email aktif di Supabase sehingga session belum ada,
          // trigger database tetap menyimpan profil awal tanpa membatalkan signUp.
          if (response.session != null) {
            rethrow;
          }
        }
      }

      if (response.session != null) {
        final savedProfile = await getCurrentProfile();
        if (savedProfile != null) {
          return savedProfile;
        }
        if (user != null) {
          return UserProfile(
            id: user.id,
            nim: cleanNim,
            fullName: cleanFullName,
            kosArea: cleanKosArea,
            role: cleanRole,
            email: user.email ?? cleanEmail,
          );
        }
      }

      return null;
    } on AuthRepositoryException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthRepositoryException(_mapAuthErrorMessage(error));
    } on PostgrestException catch (error) {
      throw AuthRepositoryException(_mapPostgrestErrorMessage(error));
    } catch (_) {
      throw const AuthRepositoryException(
        'Pendaftaran gagal diproses. Periksa koneksi internet Anda dan coba lagi.',
      );
    }
  }

  @override
  Future<UserProfile?> getCurrentProfile() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        return null;
      }

      final row = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (row == null) {
        return null;
      }

      return UserProfile.fromJson(
        row,
        fallbackEmail: user.email,
      );
    } on PostgrestException catch (error) {
      throw AuthRepositoryException(_mapPostgrestErrorMessage(error));
    } on AuthException catch (error) {
      throw AuthRepositoryException(_mapAuthErrorMessage(error));
    } catch (_) {
      throw const AuthRepositoryException(
        'Gagal memuat profil pengguna. Periksa koneksi internet Anda.',
      );
    }
  }

  @override
  Future<UserProfile?> updateProfile({
    required String fullName,
    required String kosArea,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw const AuthRepositoryException(
          'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
        );
      }

      final cleanFullName = fullName.trim();
      final cleanKosArea = kosArea.trim();

      await _client
          .from('profiles')
          .update(<String, dynamic>{
            'full_name': cleanFullName,
            'kos_area': cleanKosArea,
          })
          .eq('id', user.id);

      return await getCurrentProfile();
    } on AuthRepositoryException {
      rethrow;
    } on PostgrestException catch (error) {
      throw AuthRepositoryException(_mapPostgrestErrorMessage(error));
    } on AuthException catch (error) {
      throw AuthRepositoryException(_mapAuthErrorMessage(error));
    } catch (_) {
      throw const AuthRepositoryException(
        'Gagal memperbarui profil pengguna. Periksa koneksi internet Anda.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw AuthRepositoryException(_mapAuthErrorMessage(error));
    } catch (_) {
      throw const AuthRepositoryException(
        'Gagal keluar dari sesi. Silakan coba lagi.',
      );
    }
  }

  String _mapAuthErrorMessage(AuthException error) {
    final lower = error.message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Email atau kata sandi salah. Silakan periksa kembali.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already exists')) {
      return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
    }
    if (lower.contains('password should be at least')) {
      return 'Kata sandi minimal terdiri dari 6 karakter.';
    }
    if (lower.contains('rate limit') || lower.contains('too many requests')) {
      return 'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.';
    }
    if (lower.contains('network') || lower.contains('socket')) {
      return 'Koneksi jaringan bermasalah. Periksa internet Anda.';
    }
    return error.message.isNotEmpty
        ? error.message
        : 'Terjadi kendala autentikasi. Silakan coba lagi.';
  }

  String _mapPostgrestErrorMessage(PostgrestException error) {
    final lower = error.message.toLowerCase();
    if (lower.contains('duplicate key') || lower.contains('unique')) {
      return 'Data profil sudah terdaftar pada akun lain.';
    }
    if (lower.contains('row-level security')) {
      return 'Akses profil ditolak oleh kebijakan keamanan (RLS).';
    }
    return 'Gagal memproses data profil di server (${error.message}).';
  }
}
