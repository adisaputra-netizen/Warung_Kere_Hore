import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/sqlite_helper.dart';

class WarungMenuDraft {
  const WarungMenuDraft({
    required this.menuName,
    required this.price,
    required this.category,
    required this.foodType,
  });

  final String menuName;
  final int price;
  final String category;
  final String foodType;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'menu_name': menuName.trim(),
    'price': price,
    'category': category,
    'food_type': foodType,
  };
}

class WarungSubmission {
  const WarungSubmission({
    required this.name,
    required this.halalStatus,
    required this.menus,
    required this.addressLandmark,
    this.latitude,
    this.longitude,
    this.localPhotoPath,
  });

  final String name;
  final String halalStatus;
  final List<WarungMenuDraft> menus;
  final String addressLandmark;
  final double? latitude;
  final double? longitude;
  final String? localPhotoPath;

  bool get containsPork => menus.any((menu) => menu.foodType == 'Babi');

  String get resolvedHalalStatus =>
      containsPork ? AppConstants.halalStatusNonHalal : halalStatus;

  int get priceMin =>
      menus.map((menu) => menu.price).reduce((a, b) => a < b ? a : b);

  int get priceMax =>
      menus.map((menu) => menu.price).reduce((a, b) => a > b ? a : b);

  Map<String, dynamic> toDraftJson() => <String, dynamic>{
    'name': name.trim(),
    'halal_status': resolvedHalalStatus,
    'price_min': priceMin,
    'price_max': priceMax,
    'menus_json': jsonEncode(menus.map((menu) => menu.toJson()).toList()),
    'address_landmark': addressLandmark.trim(),
    'latitude': latitude,
    'longitude': longitude,
    'local_photo_path': localPhotoPath,
  };
}

class WarungSubmitException implements Exception {
  const WarungSubmitException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class WarungSubmitRepository {
  Future<String?> pickPhoto({required ImageSource source});

  Future<void> submitOnline(WarungSubmission submission);

  Future<void> saveDraftOffline(WarungSubmission submission);
}

class SupabaseWarungSubmitRepository implements WarungSubmitRepository {
  SupabaseWarungSubmitRepository({
    this._client,
    ImagePicker? imagePicker,
    SqliteHelper? sqliteHelper,
  }) : _imagePicker = imagePicker ?? ImagePicker(),
       _sqliteHelper = sqliteHelper ?? SqliteHelper.instance;

  final SupabaseClient? _client;
  final ImagePicker _imagePicker;
  final SqliteHelper _sqliteHelper;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  @override
  Future<String?> pickPhoto({required ImageSource source}) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1080,
        imageQuality: 75,
      );
      if (picked == null) {
        return null;
      }

      final userId = _requireUserId();
      final sourceFile = File(picked.path);
      if (!await sourceFile.exists()) {
        throw const WarungSubmitException(
          'Foto tidak dapat dibaca. Silakan pilih atau ambil foto lagi.',
        );
      }

      final appDirectory = await getDatabasesPath();
      final photoDirectory = Directory(
        p.join(appDirectory, 'warung_draft_photos', userId),
      );
      await photoDirectory.create(recursive: true);
      final savedFile = await sourceFile.copy(
        p.join(
          photoDirectory.path,
          '${DateTime.now().microsecondsSinceEpoch}.jpg',
        ),
      );

      if (await savedFile.length() > 2 * 1024 * 1024) {
        await savedFile.delete();
        throw const WarungSubmitException(
          'Ukuran foto masih lebih dari 2 MB. Silakan gunakan foto lain.',
        );
      }
      return savedFile.path;
    } on PlatformException {
      throw const WarungSubmitException(
        'Kamera atau galeri tidak dapat dibuka. Periksa izin aplikasi lalu coba lagi.',
      );
    } on FileSystemException {
      throw const WarungSubmitException(
        'Foto tidak dapat disimpan di perangkat. Periksa ruang penyimpanan lalu coba lagi.',
      );
    }
  }

  @override
  Future<void> submitOnline(WarungSubmission submission) async {
    final userId = _requireUserId();
    String? storagePath;

    try {
      String? photoUrl;
      final localPhotoPath = submission.localPhotoPath;
      if (localPhotoPath != null) {
        final photo = File(localPhotoPath);
        if (!await photo.exists()) {
          throw const WarungSubmitException(
            'File foto tidak ditemukan. Silakan pilih foto kembali.',
          );
        }

        storagePath = '$userId/${DateTime.now().microsecondsSinceEpoch}.jpg';
        await _supabase.storage
            .from('warung-photos')
            .upload(
              storagePath,
              photo,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: false,
              ),
            );
        photoUrl = _supabase.storage
            .from('warung-photos')
            .getPublicUrl(storagePath);
      }

      final insertedWarung = await _supabase
          .from('warungs')
          .insert(<String, dynamic>{
            'submitted_by': userId,
            'name': submission.name.trim(),
            'halal_status': submission.resolvedHalalStatus,
            'price_min': submission.priceMin,
            'price_max': submission.priceMax,
            'address_landmark': submission.addressLandmark.trim(),
            'latitude': submission.latitude,
            'longitude': submission.longitude,
            'photo_url': photoUrl,
            'status': AppConstants.warungStatusPending,
          })
          .select('id')
          .single();

      final warungId = insertedWarung['id'].toString();
      await _supabase
          .from('warung_menus')
          .insert(
            submission.menus
                .map(
                  (menu) => <String, dynamic>{
                    'warung_id': warungId,
                    ...menu.toJson(),
                  },
                )
                .toList(growable: false),
          );
    } on WarungSubmitException {
      rethrow;
    } on SocketException {
      throw const WarungSubmitException(
        'Koneksi internet terputus. Simpan pengajuan sebagai draft offline atau coba lagi.',
      );
    } on PostgrestException {
      throw const WarungSubmitException(
        'Pengajuan belum berhasil dikirim. Periksa data dan koneksi internet, lalu coba lagi.',
      );
    } on StorageException {
      throw const WarungSubmitException(
        'Foto gagal diunggah. Periksa koneksi internet lalu coba lagi.',
      );
    } on FileSystemException {
      throw const WarungSubmitException(
        'File foto tidak dapat dibaca. Silakan pilih foto kembali.',
      );
    }
  }

  @override
  Future<void> saveDraftOffline(WarungSubmission submission) async {
    final userId = _requireUserId();
    try {
      final database = await _sqliteHelper.database;
      await _ensureDraftUserColumn(database);
      await database.insert(
        SqliteHelper.tableOfflineWarungDrafts,
        <String, Object?>{
          'user_id': userId,
          ...submission.toDraftJson(),
          'last_sync_error': null,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
    } on WarungSubmitException {
      rethrow;
    } on DatabaseException {
      throw const WarungSubmitException(
        'Draft belum dapat disimpan. Periksa ruang penyimpanan perangkat lalu coba lagi.',
      );
    } on FileSystemException {
      throw const WarungSubmitException(
        'Draft belum dapat disimpan di perangkat. Periksa ruang penyimpanan lalu coba lagi.',
      );
    }
  }

  Future<void> _ensureDraftUserColumn(Database database) async {
    final columns = await database.rawQuery(
      'PRAGMA table_info(${SqliteHelper.tableOfflineWarungDrafts})',
    );
    if (columns.any((column) => column['name'] == 'user_id')) {
      return;
    }

    // SQLite v1 has no owner column; add it here until the shared v2 migration lands.
    await database.execute(
      'ALTER TABLE ${SqliteHelper.tableOfflineWarungDrafts} '
      'ADD COLUMN user_id TEXT',
    );
  }

  String _requireUserId() {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null || userId.trim().isEmpty) {
        throw const WarungSubmitException(
          'Sesi akun tidak ditemukan. Masuk kembali sebelum mengirim atau menyimpan draft.',
        );
      }
      return userId;
    } on WarungSubmitException {
      rethrow;
    } catch (_) {
      throw const WarungSubmitException(
        'Layanan akun belum siap. Periksa koneksi lalu coba lagi.',
      );
    }
  }
}
