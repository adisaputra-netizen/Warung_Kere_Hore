import 'dart:convert';
import 'dart:io';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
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

class WarungLocation {
  const WarungLocation({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class WarungLocationException implements Exception {
  const WarungLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class WarungOfflineDraft {
  const WarungOfflineDraft({
    required this.id,
    required this.userId,
    required this.name,
    required this.halalStatus,
    required this.priceMin,
    required this.priceMax,
    required this.menus,
    required this.addressLandmark,
    required this.latitude,
    required this.longitude,
    required this.localPhotoPath,
    required this.lastSyncError,
    required this.createdAt,
    required this.updatedAt,
    this.menuDataError,
  });

  final int id;
  final String userId;
  final String name;
  final String halalStatus;
  final int priceMin;
  final int priceMax;
  final List<WarungMenuDraft> menus;
  final String addressLandmark;
  final double? latitude;
  final double? longitude;
  final String? localPhotoPath;
  final String? lastSyncError;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? menuDataError;

  factory WarungOfflineDraft.fromMap(Map<String, Object?> row) {
    final menus = <WarungMenuDraft>[];
    String? menuDataError;
    try {
      final decodedMenus = jsonDecode((row['menus_json'] ?? '').toString());
      if (decodedMenus is! List) {
        menuDataError = 'Format daftar menu pada draft tidak valid.';
      } else {
        for (final rawMenu in decodedMenus) {
          if (rawMenu is! Map) {
            menuDataError = 'Ada data menu draft yang tidak valid.';
            continue;
          }
          final menu = Map<String, dynamic>.from(rawMenu);
          menus.add(
            WarungMenuDraft(
              menuName: (menu['menu_name'] ?? '').toString(),
              price: _parseDraftInt(menu['price']),
              category: (menu['category'] ?? '').toString(),
              foodType: (menu['food_type'] ?? '').toString(),
            ),
          );
        }
      }
    } on FormatException {
      menuDataError = 'Data menu draft tidak dapat dibaca.';
    }

    return WarungOfflineDraft(
      id: _parseDraftInt(row['id']),
      userId: (row['user_id'] ?? '').toString(),
      name: (row['name'] ?? '').toString(),
      halalStatus: (row['halal_status'] ?? '').toString(),
      priceMin: _parseDraftInt(row['price_min']),
      priceMax: _parseDraftInt(row['price_max']),
      menus: List<WarungMenuDraft>.unmodifiable(menus),
      addressLandmark: (row['address_landmark'] ?? '').toString(),
      latitude: _parseDraftDouble(row['latitude']),
      longitude: _parseDraftDouble(row['longitude']),
      localPhotoPath: _nullableDraftString(row['local_photo_path']),
      lastSyncError: _nullableDraftString(row['last_sync_error']),
      createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()),
      updatedAt: DateTime.tryParse((row['updated_at'] ?? '').toString()),
      menuDataError: menuDataError,
    );
  }

  String? get validationError {
    if (menuDataError != null) {
      return menuDataError;
    }
    if (name.trim().isEmpty) {
      return 'Nama warung wajib diisi sebelum draft disinkronkan.';
    }
    if (!AppConstants.halalStatuses.contains(halalStatus)) {
      return 'Status kehalalan draft tidak valid. Edit draft sebelum sinkronisasi.';
    }
    if (addressLandmark.trim().isEmpty) {
      return 'Patokan alamat kos atau gang wajib diisi sebelum sinkronisasi.';
    }
    if (menus.isEmpty) {
      return 'Draft belum memiliki menu. Edit draft dan tambahkan minimal satu menu.';
    }
    for (final menu in menus) {
      if (menu.menuName.trim().isEmpty || menu.price <= 0) {
        return 'Nama dan harga setiap menu harus valid sebelum sinkronisasi.';
      }
      if (!AppConstants.foodCategories.contains(menu.category) ||
          !AppConstants.foodTypes.contains(menu.foodType)) {
        return 'Kategori atau jenis bahan menu tidak valid. Edit draft sebelum sinkronisasi.';
      }
    }
    if (priceMin <= 0 || priceMax < priceMin) {
      return 'Kisaran harga draft tidak valid. Edit draft sebelum sinkronisasi.';
    }
    return null;
  }

  WarungSubmission toSubmission() => WarungSubmission(
    name: name,
    halalStatus: menus.any((menu) => menu.foodType == 'Babi')
        ? AppConstants.halalStatusNonHalal
        : halalStatus,
    menus: menus,
    addressLandmark: addressLandmark,
    latitude: latitude,
    longitude: longitude,
    localPhotoPath: localPhotoPath,
  );

  Map<String, dynamic> toFormArguments() => <String, dynamic>{
    'id': id,
    'name': name,
    'halal_status': menus.any((menu) => menu.foodType == 'Babi')
        ? AppConstants.halalStatusNonHalal
        : halalStatus,
    'price_min': priceMin,
    'price_max': priceMax,
    'menus': menus.map((menu) => menu.toJson()).toList(growable: false),
    'address_landmark': addressLandmark,
    'latitude': latitude,
    'longitude': longitude,
    'local_photo_path': localPhotoPath,
  };
}

class WarungSubmissionHistory {
  const WarungSubmissionHistory({
    required this.id,
    required this.name,
    required this.status,
    required this.curatorNote,
    required this.createdAt,
    required this.halalStatus,
    required this.priceMin,
    required this.priceMax,
    required this.addressLandmark,
    required this.latitude,
    required this.longitude,
    required this.photoUrl,
    required this.menus,
  });

  final String id;
  final String name;
  final String status;
  final String? curatorNote;
  final DateTime? createdAt;
  final String halalStatus;
  final int priceMin;
  final int priceMax;
  final String addressLandmark;
  final double? latitude;
  final double? longitude;
  final String? photoUrl;
  final List<WarungMenuDraft> menus;

  factory WarungSubmissionHistory.fromMap(Map<String, dynamic> row) {
    final rawMenus = row['warung_menus'];
    final menus = rawMenus is List
        ? rawMenus
              .whereType<Map>()
              .map((rawMenu) => Map<String, dynamic>.from(rawMenu))
              .map(
                (menu) => WarungMenuDraft(
                  menuName: (menu['menu_name'] ?? '').toString(),
                  price: _parseDraftInt(menu['price']),
                  category: (menu['category'] ?? '').toString(),
                  foodType: (menu['food_type'] ?? '').toString(),
                ),
              )
              .toList(growable: false)
        : const <WarungMenuDraft>[];
    return WarungSubmissionHistory(
      id: (row['id'] ?? '').toString(),
      name: (row['name'] ?? '').toString(),
      status: (row['status'] ?? '').toString(),
      curatorNote: _nullableDraftString(row['curator_note']),
      createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()),
      halalStatus: (row['halal_status'] ?? '').toString(),
      priceMin: _parseDraftInt(row['price_min']),
      priceMax: _parseDraftInt(row['price_max']),
      addressLandmark: (row['address_landmark'] ?? '').toString(),
      latitude: _parseDraftDouble(row['latitude']),
      longitude: _parseDraftDouble(row['longitude']),
      photoUrl: _nullableDraftString(row['photo_url']),
      menus: List<WarungMenuDraft>.unmodifiable(menus),
    );
  }

  Map<String, dynamic> toResubmitArguments() => <String, dynamic>{
    'id': id,
    'name': name,
    'status': status,
    'curator_note': curatorNote,
    'halal_status': halalStatus,
    'price_min': priceMin,
    'price_max': priceMax,
    'address_landmark': addressLandmark,
    'latitude': latitude,
    'longitude': longitude,
    'photo_url': photoUrl,
    'menus': menus.map((menu) => menu.toJson()).toList(growable: false),
  };
}

abstract interface class WarungSubmitRepository {
  Future<String?> pickPhoto({required ImageSource source});

  Future<WarungLocation> getCurrentLocation();

  Future<void> submitOnline(WarungSubmission submission);

  Future<void> saveDraftOffline(WarungSubmission submission);

  Future<List<WarungOfflineDraft>> fetchOfflineDrafts();

  Future<void> deleteOfflineDraft(int draftId);

  Future<void> syncOfflineDraft(int draftId);

  Future<List<WarungSubmissionHistory>> fetchSubmissionHistory();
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
  Future<WarungLocation> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const WarungLocationException(
          'GPS sedang mati. Aktifkan lokasi atau isi patokan alamat secara manual.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const WarungLocationException(
          'Izin lokasi ditolak. Ubah izin di Pengaturan atau isi patokan alamat secara manual.',
        );
      }
      if (permission == LocationPermission.denied) {
        throw const WarungLocationException(
          'Izin lokasi belum diberikan. Izinkan akses lokasi atau isi patokan alamat secara manual.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return WarungLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on WarungLocationException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const WarungLocationException(
        'GPS sedang mati. Aktifkan lokasi atau isi patokan alamat secara manual.',
      );
    } on PermissionDeniedException {
      throw const WarungLocationException(
        'Izin lokasi tidak tersedia. Periksa izin aplikasi atau isi patokan alamat secara manual.',
      );
    } on TimeoutException {
      throw const WarungLocationException(
        'Pencarian GPS terlalu lama. Coba lagi atau isi patokan alamat secara manual.',
      );
    } on PlatformException {
      throw const WarungLocationException(
        'Lokasi tidak dapat diakses saat ini. Isi patokan alamat secara manual.',
      );
    }
  }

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

  @override
  Future<List<WarungOfflineDraft>> fetchOfflineDrafts() async {
    final userId = _requireUserId();
    try {
      final database = await _sqliteHelper.database;
      await _ensureDraftUserColumn(database);
      final rows = await database.query(
        SqliteHelper.tableOfflineWarungDrafts,
        where: 'user_id = ?',
        whereArgs: <Object?>[userId],
        orderBy: 'updated_at DESC, id DESC',
      );
      return rows
          .map(
            (row) => WarungOfflineDraft.fromMap(Map<String, Object?>.from(row)),
          )
          .toList(growable: false);
    } on WarungSubmitException {
      rethrow;
    } on DatabaseException {
      throw const WarungSubmitException(
        'Draft lokal belum dapat dibaca. Coba muat ulang beberapa saat lagi.',
      );
    }
  }

  @override
  Future<void> deleteOfflineDraft(int draftId) async {
    final userId = _requireUserId();
    try {
      final database = await _sqliteHelper.database;
      await _ensureDraftUserColumn(database);
      final deletedCount = await database.delete(
        SqliteHelper.tableOfflineWarungDrafts,
        where: 'id = ? AND user_id = ?',
        whereArgs: <Object?>[draftId, userId],
      );
      if (deletedCount == 0) {
        throw const WarungSubmitException(
          'Draft tidak ditemukan atau sudah dihapus.',
        );
      }
    } on WarungSubmitException {
      rethrow;
    } on DatabaseException {
      throw const WarungSubmitException(
        'Draft belum dapat dihapus. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<void> syncOfflineDraft(int draftId) async {
    final userId = _requireUserId();
    final database = await _sqliteHelper.database;
    await _ensureDraftUserColumn(database);
    final rows = await database.query(
      SqliteHelper.tableOfflineWarungDrafts,
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[draftId, userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const WarungSubmitException(
        'Draft tidak ditemukan untuk akun ini.',
      );
    }

    final draft = WarungOfflineDraft.fromMap(
      Map<String, Object?>.from(rows.first),
    );
    try {
      final validationError = draft.validationError;
      if (validationError != null) {
        throw WarungSubmitException(validationError);
      }

      await submitOnline(draft.toSubmission());
      final deletedCount = await database.delete(
        SqliteHelper.tableOfflineWarungDrafts,
        where: 'id = ? AND user_id = ?',
        whereArgs: <Object?>[draftId, userId],
      );
      if (deletedCount == 0) {
        throw const WarungSubmitException(
          'Pengajuan terkirim, tetapi draft lokal tidak dapat dihapus. Hapus draft ini secara manual agar tidak terkirim dua kali.',
        );
      }
    } on WarungSubmitException catch (error) {
      await _saveDraftSyncError(database, draftId, userId, error.message);
      rethrow;
    } on DatabaseException {
      const message =
          'Sinkronisasi belum selesai. Draft tetap tersimpan; periksa ruang penyimpanan lalu coba lagi.';
      await _saveDraftSyncError(database, draftId, userId, message);
      throw const WarungSubmitException(message);
    } catch (_) {
      const message =
          'Sinkronisasi gagal. Draft tetap tersimpan; periksa koneksi lalu coba lagi.';
      await _saveDraftSyncError(database, draftId, userId, message);
      throw const WarungSubmitException(message);
    }
  }

  @override
  Future<List<WarungSubmissionHistory>> fetchSubmissionHistory() async {
    final userId = _requireUserId();
    try {
      final response = await _supabase
          .from('warungs')
          .select(
            'id, name, status, curator_note, created_at, halal_status, '
            'price_min, price_max, address_landmark, latitude, longitude, '
            'photo_url, warung_menus (*)',
          )
          .eq('submitted_by', userId)
          .order('created_at', ascending: false);
      return (response as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(WarungSubmissionHistory.fromMap)
          .toList(growable: false);
    } on WarungSubmitException {
      rethrow;
    } on SocketException {
      throw const WarungSubmitException(
        'Riwayat pengajuan tidak dapat dimuat karena koneksi internet terputus.',
      );
    } on PostgrestException {
      throw const WarungSubmitException(
        'Riwayat pengajuan belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  Future<void> _saveDraftSyncError(
    Database database,
    int draftId,
    String userId,
    String message,
  ) async {
    await database.update(
      SqliteHelper.tableOfflineWarungDrafts,
      <String, Object?>{
        'last_sync_error': message,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[draftId, userId],
    );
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

int _parseDraftInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double? _parseDraftDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '');
}

String? _nullableDraftString(Object? value) {
  final normalized = value?.toString().trim() ?? '';
  return normalized.isEmpty ? null : normalized;
}
