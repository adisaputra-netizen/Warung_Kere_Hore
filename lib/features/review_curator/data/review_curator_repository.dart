import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';

/// Pengecualian terstruktur untuk modul ulasan anak kos & kurator agar pesan
/// kesalahan ke pengguna selalu jelas dan ramah.
class ReviewCuratorException implements Exception {
  const ReviewCuratorException(
    this.message, {
    this.isDuplicateReview = false,
    this.isRlsDenied = false,
  });

  final String message;

  /// Bernilai `true` apabila error dipicu oleh constraint `UNIQUE(warung_id, user_id)`.
  final bool isDuplicateReview;

  /// Bernilai `true` apabila aksi ditolak oleh kebijakan RLS Supabase / peran bukan Kurator.
  final bool isRlsDenied;

  @override
  String toString() => message;
}

/// Model data ulasan anak kos pada tabel `public.reviews`.
class WarungReview {
  const WarungReview({
    required this.id,
    required this.warungId,
    required this.userId,
    required this.score,
    required this.tasteLabel,
    required this.portionSize,
    required this.comment,
    this.reviewerName,
    this.createdAt,
  });

  final String id;
  final String warungId;
  final String userId;
  final int score;
  final String tasteLabel;
  final String portionSize;
  final String comment;
  final String? reviewerName;
  final DateTime? createdAt;

  factory WarungReview.fromJson(Map<String, dynamic> json) {
    final parsedScore = _parseScore(json['score']);
    final rawLabel = (json['taste_label'] ?? '').toString().trim();
    final resolvedTasteLabel = rawLabel.isNotEmpty
        ? rawLabel
        : AppConstants.getRatingLabel(parsedScore);

    final rawCreatedAt = json['created_at'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is String && rawCreatedAt.isNotEmpty) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    }

    String? resolvedReviewerName;
    final rawProfile = json['profiles'];
    if (rawProfile is Map<String, dynamic>) {
      final fullName = (rawProfile['full_name'] ?? '').toString().trim();
      if (fullName.isNotEmpty) {
        resolvedReviewerName = fullName;
      }
    } else if (json['reviewer_name'] != null) {
      final name = json['reviewer_name'].toString().trim();
      if (name.isNotEmpty) {
        resolvedReviewerName = name;
      }
    }

    return WarungReview(
      id: (json['id'] ?? '').toString(),
      warungId: (json['warung_id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      score: parsedScore,
      tasteLabel: resolvedTasteLabel,
      portionSize: (json['portion_size'] ?? '').toString().trim(),
      comment: (json['comment'] ?? '').toString(),
      reviewerName: resolvedReviewerName,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'warung_id': warungId,
      'user_id': userId,
      'score': score,
      'taste_label': tasteLabel,
      'portion_size': portionSize,
      'comment': comment,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}

/// Opsi pengurutan daftar ulasan warung pada Screen 14 (`TASK-14`).
enum ReviewSortOrder {
  newest('Terbaru'),
  highestScore('Skor Tertinggi'),
  lowestScore('Skor Terendah');

  const ReviewSortOrder(this.label);

  /// Label yang ditampilkan pada chip filter di UI.
  final String label;
}

/// Model item menu (`warung_menus`) yang ditinjau oleh Kurator pada Screen 15.
class PendingWarungMenu {
  const PendingWarungMenu({
    required this.id,
    required this.warungId,
    required this.menuName,
    required this.price,
    required this.category,
    required this.foodType,
  });

  final String id;
  final String warungId;
  final String menuName;
  final int price;
  final String category;
  final String foodType;

  /// Bernilai `true` bila menu menggunakan jenis bahan `Babi` (mengunci `NON_HALAL`).
  bool get isPork => foodType.trim().toLowerCase() == 'babi';

  factory PendingWarungMenu.fromJson(Map<String, dynamic> json) {
    return PendingWarungMenu(
      id: (json['id'] ?? '').toString(),
      warungId: (json['warung_id'] ?? '').toString(),
      menuName: (json['menu_name'] ?? json['name'] ?? '').toString().trim(),
      price: _parseIntValue(json['price']),
      category: (json['category'] ?? '').toString().trim(),
      foodType: (json['food_type'] ?? json['type'] ?? '').toString().trim(),
    );
  }
}

/// Model pengajuan warung berstatus `PENDING` untuk moderasi Kurator (`TASK-15`).
class PendingWarungSubmission {
  const PendingWarungSubmission({
    required this.id,
    required this.submittedBy,
    required this.name,
    required this.halalStatus,
    required this.priceMin,
    required this.priceMax,
    required this.addressLandmark,
    required this.status,
    this.submitterName,
    this.latitude,
    this.longitude,
    this.photoUrl,
    this.curatorNote,
    this.verifiedBy,
    this.createdAt,
    this.menus = const <PendingWarungMenu>[],
  });

  final String id;
  final String submittedBy;
  final String? submitterName;
  final String name;
  final String halalStatus;
  final int priceMin;
  final int priceMax;
  final String addressLandmark;
  final double? latitude;
  final double? longitude;
  final String? photoUrl;
  final String status;
  final String? curatorNote;
  final String? verifiedBy;
  final DateTime? createdAt;
  final List<PendingWarungMenu> menus;

  /// Bernilai `true` jika minimal satu menu berjenis `Babi`.
  bool get containsPork => menus.any((menu) => menu.isPork);

  /// Status kehalalan efektif (wajib `NON_HALAL` bila terdapat menu `Babi`).
  String get effectiveHalalStatus =>
      containsPork ? AppConstants.halalStatusNonHalal : halalStatus;

  /// Harga minimum aktual dari daftar `warung_menus` (bila menu tersedia).
  int? get menuMinPrice {
    final prices = menus.map((m) => m.price).where((p) => p > 0).toList();
    if (prices.isEmpty) {
      return null;
    }
    return prices.reduce((a, b) => a < b ? a : b);
  }

  /// Harga maksimum aktual dari daftar `warung_menus` (bila menu tersedia).
  int? get menuMaxPrice {
    final prices = menus.map((m) => m.price).where((p) => p > 0).toList();
    if (prices.isEmpty) {
      return null;
    }
    return prices.reduce((a, b) => a > b ? a : b);
  }

  factory PendingWarungSubmission.fromJson(Map<String, dynamic> json) {
    final rawMenus = json['warung_menus'];
    final parsedMenus = rawMenus is List
        ? rawMenus
              .whereType<Map<String, dynamic>>()
              .map(PendingWarungMenu.fromJson)
              .toList(growable: false)
        : const <PendingWarungMenu>[];

    final String resolvedHalalStatus;
    if (json['is_halal'] is bool) {
      resolvedHalalStatus = (json['is_halal'] as bool)
          ? AppConstants.halalStatusHalal
          : AppConstants.halalStatusNonHalal;
    } else {
      final rawHalal =
          (json['halal_status'] ?? AppConstants.halalStatusHalal)
              .toString()
              .trim()
              .toUpperCase();
      resolvedHalalStatus = rawHalal == AppConstants.halalStatusNonHalal
          ? AppConstants.halalStatusNonHalal
          : AppConstants.halalStatusHalal;
    }

    String? resolvedSubmitterName;
    final rawProfile = json['profiles'];
    if (rawProfile is Map<String, dynamic>) {
      final fullName = (rawProfile['full_name'] ?? '').toString().trim();
      if (fullName.isNotEmpty) {
        resolvedSubmitterName = fullName;
      }
    }

    final rawPhoto =
        (json['photo_url'] ?? json['food_photo_url'] ?? '').toString().trim();
    final rawLandmark =
        (json['address_landmark'] ?? json['address_note'] ?? '')
            .toString()
            .trim();
    final rawNote = (json['curator_note'] ?? '').toString().trim();
    final rawVerifiedBy = (json['verified_by'] ?? '').toString().trim();
    final rawCreatedAt = json['created_at'];

    var parsedMin = _parseIntValue(json['price_min']);
    var parsedMax = _parseIntValue(json['price_max']);
    final menuPrices =
        parsedMenus.map((m) => m.price).where((p) => p > 0).toList();
    if (menuPrices.isNotEmpty) {
      if (parsedMin <= 0) {
        parsedMin = menuPrices.reduce((a, b) => a < b ? a : b);
      }
      if (parsedMax <= 0) {
        parsedMax = menuPrices.reduce((a, b) => a > b ? a : b);
      }
    }

    return PendingWarungSubmission(
      id: (json['id'] ?? '').toString(),
      submittedBy: (json['submitted_by'] ?? '').toString(),
      submitterName: resolvedSubmitterName,
      name: (json['name'] ?? '').toString().trim(),
      halalStatus: resolvedHalalStatus,
      priceMin: parsedMin,
      priceMax: parsedMax,
      addressLandmark: rawLandmark,
      latitude: _parseDoubleValue(json['latitude'] ?? json['lat']),
      longitude: _parseDoubleValue(json['longitude'] ?? json['lng']),
      photoUrl: rawPhoto.isEmpty ? null : rawPhoto,
      status: (json['status'] ?? AppConstants.warungStatusPending)
          .toString()
          .trim(),
      curatorNote: rawNote.isEmpty ? null : rawNote,
      verifiedBy: rawVerifiedBy.isEmpty ? null : rawVerifiedBy,
      createdAt: rawCreatedAt is String && rawCreatedAt.isNotEmpty
          ? DateTime.tryParse(rawCreatedAt)
          : null,
      menus: parsedMenus,
    );
  }
}

/// Kontrak abstrak repository modul `review_curator` untuk mendukung
/// Dependency Injection & automated testing memakai *fake repository*.
abstract interface class ReviewCuratorRepository {
  /// Mengembalikan UUID pengguna yang sedang login (`null` jika belum login).
  String? get currentUserId;

  /// Mengambil seluruh ulasan anak kos untuk [warungId] dengan urutan [sortOrder].
  Future<List<WarungReview>> fetchWarungReviews(
    String warungId, {
    ReviewSortOrder sortOrder = ReviewSortOrder.newest,
  });

  /// Mengambil ulasan milik pengguna aktif pada [warungId], atau `null`
  /// apabila pengguna belum pernah mengulas warung tersebut.
  Future<WarungReview?> fetchUserReviewForWarung(String warungId);

  /// Menyimpan ulasan baru ke tabel `reviews` dengan label rasa otomatis.
  Future<WarungReview> createReview({
    required String warungId,
    required int score,
    required String portionSize,
    required String comment,
  });

  /// Memperbarui ulasan milik pengguna aktif sendiri pada tabel `reviews`.
  Future<WarungReview> updateReview({
    required String reviewId,
    required String warungId,
    required int score,
    required String portionSize,
    required String comment,
  });

  /// Menghapus ulasan milik pengguna aktif sendiri pada tabel `reviews`.
  Future<void> deleteReview({
    required String reviewId,
    required String warungId,
  });

  /// Memeriksa apakah pengguna aktif memiliki peran `KURATOR` pada tabel `profiles`.
  Future<bool> isCurrentUserKurator();

  /// Mengambil antrean pengajuan warung berstatus `PENDING` beserta `warung_menus`
  /// (khusus akun `KURATOR` dan dilindungi Supabase RLS).
  Future<List<PendingWarungSubmission>> fetchPendingWarungs();

  /// Menyetujui (`APPROVED`) atau menolak (`REJECTED`) pengajuan warung beserta
  /// verifikasi status halal, harga, `verified_by`, dan `curator_note`.
  Future<void> moderateWarung({
    required String warungId,
    required String decisionStatus,
    required String halalStatus,
    int? priceMin,
    int? priceMax,
    String? curatorNote,
  });
}

/// Implementasi konkret [ReviewCuratorRepository] yang terhubung ke Supabase.
class SupabaseReviewCuratorRepository implements ReviewCuratorRepository {
  SupabaseReviewCuratorRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  static const String _reviewColumns =
      'id, warung_id, user_id, score, taste_label, portion_size, comment, created_at';

  static const String _reviewColumnsWithProfile =
      'id, warung_id, user_id, score, taste_label, portion_size, comment, created_at, profiles(full_name)';

  @override
  String? get currentUserId => _supabase.auth.currentUser?.id;

  @override
  Future<List<WarungReview>> fetchWarungReviews(
    String warungId, {
    ReviewSortOrder sortOrder = ReviewSortOrder.newest,
  }) async {
    final trimmedWarungId = warungId.trim();
    if (trimmedWarungId.isEmpty) {
      throw const ReviewCuratorException('ID warung tidak valid.');
    }

    try {
      final response = await _queryWarungReviews(
        warungId: trimmedWarungId,
        columns: _reviewColumnsWithProfile,
        sortOrder: sortOrder,
      );
      return _parseReviewRows(response);
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Periksa Wi-Fi atau data seluler lalu coba lagi.',
      );
    } on PostgrestException catch (error) {
      final lower = error.message.toLowerCase();
      if (lower.contains('relationship') || lower.contains('profiles')) {
        try {
          final fallbackResponse = await _queryWarungReviews(
            warungId: trimmedWarungId,
            columns: _reviewColumns,
            sortOrder: sortOrder,
          );
          return _parseReviewRows(fallbackResponse);
        } on SocketException {
          throw const ReviewCuratorException(
            'Koneksi internet terputus. Periksa Wi-Fi atau data seluler lalu coba lagi.',
          );
        } on PostgrestException catch (fallbackError) {
          throw _mapPostgrestException(
            fallbackError,
            mutationType: _ReviewMutationType.read,
          );
        }
      }
      throw _mapPostgrestException(
        error,
        mutationType: _ReviewMutationType.read,
      );
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Gagal memuat daftar ulasan warung. Silakan coba lagi.',
      );
    }
  }

  Future<dynamic> _queryWarungReviews({
    required String warungId,
    required String columns,
    required ReviewSortOrder sortOrder,
  }) {
    final baseQuery = _supabase
        .from('reviews')
        .select(columns)
        .eq('warung_id', warungId);

    switch (sortOrder) {
      case ReviewSortOrder.newest:
        return baseQuery.order('created_at', ascending: false);
      case ReviewSortOrder.highestScore:
        return baseQuery
            .order('score', ascending: false)
            .order('created_at', ascending: false);
      case ReviewSortOrder.lowestScore:
        return baseQuery
            .order('score', ascending: true)
            .order('created_at', ascending: false);
    }
  }

  List<WarungReview> _parseReviewRows(dynamic response) {
    return (response as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(WarungReview.fromJson)
        .toList(growable: false);
  }

  @override
  Future<WarungReview?> fetchUserReviewForWarung(String warungId) async {
    final userId = _requireAuthenticatedUserId();
    final trimmedWarungId = warungId.trim();
    if (trimmedWarungId.isEmpty) {
      throw const ReviewCuratorException('ID warung tidak valid.');
    }

    try {
      final response = await _supabase
          .from('reviews')
          .select(_reviewColumns)
          .eq('warung_id', trimmedWarungId)
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      return WarungReview.fromJson(response);
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Periksa Wi-Fi atau data seluler lalu coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(
        error,
        mutationType: _ReviewMutationType.read,
      );
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Gagal memeriksa ulasan sebelumnya. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<WarungReview> createReview({
    required String warungId,
    required int score,
    required String portionSize,
    required String comment,
  }) async {
    final userId = _requireAuthenticatedUserId();
    final validated = _validatePayload(
      warungId: warungId,
      score: score,
      portionSize: portionSize,
      comment: comment,
    );

    try {
      final response = await _supabase
          .from('reviews')
          .insert(<String, dynamic>{
            'warung_id': validated.warungId,
            'user_id': userId,
            'score': validated.score,
            'taste_label': validated.tasteLabel,
            'portion_size': validated.portionSize,
            'comment': validated.comment,
          })
          .select(_reviewColumns)
          .single();

      return WarungReview.fromJson(response);
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Ulasan belum terkirim, silakan coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(
        error,
        mutationType: _ReviewMutationType.insert,
      );
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Terjadi kendala saat mengirim ulasan. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<WarungReview> updateReview({
    required String reviewId,
    required String warungId,
    required int score,
    required String portionSize,
    required String comment,
  }) async {
    final userId = _requireAuthenticatedUserId();
    final trimmedReviewId = reviewId.trim();
    if (trimmedReviewId.isEmpty) {
      throw const ReviewCuratorException('ID ulasan tidak valid.');
    }

    final validated = _validatePayload(
      warungId: warungId,
      score: score,
      portionSize: portionSize,
      comment: comment,
    );

    try {
      final response = await _supabase
          .from('reviews')
          .update(<String, dynamic>{
            'score': validated.score,
            'taste_label': validated.tasteLabel,
            'portion_size': validated.portionSize,
            'comment': validated.comment,
          })
          .eq('id', trimmedReviewId)
          .eq('warung_id', validated.warungId)
          .eq('user_id', userId)
          .select(_reviewColumns)
          .maybeSingle();

      if (response == null) {
        throw const ReviewCuratorException(
          'Ulasan tidak ditemukan atau kamu tidak memiliki izin untuk memperbaruinya.',
        );
      }

      return WarungReview.fromJson(response);
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Perubahan ulasan belum tersimpan, silakan coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(
        error,
        mutationType: _ReviewMutationType.update,
      );
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Terjadi kendala saat memperbarui ulasan. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<void> deleteReview({
    required String reviewId,
    required String warungId,
  }) async {
    final userId = _requireAuthenticatedUserId();
    final trimmedReviewId = reviewId.trim();
    final trimmedWarungId = warungId.trim();

    if (trimmedReviewId.isEmpty || trimmedWarungId.isEmpty) {
      throw const ReviewCuratorException('Data ulasan tidak valid.');
    }

    try {
      final response = await _supabase
          .from('reviews')
          .delete()
          .eq('id', trimmedReviewId)
          .eq('warung_id', trimmedWarungId)
          .eq('user_id', userId)
          .select('id');

      final deletedRows = response as List<dynamic>;
      if (deletedRows.isEmpty) {
        throw const ReviewCuratorException(
          'Akses ditolak atau ulasan tidak ditemukan. Kamu hanya dapat menghapus ulasan milikmu sendiri.',
        );
      }
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Ulasan belum terhapus, silakan coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(
        error,
        mutationType: _ReviewMutationType.delete,
      );
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Terjadi kendala saat menghapus ulasan. Silakan coba lagi.',
      );
    }
  }

  String _requireAuthenticatedUserId() {
    final userId = currentUserId;
    if (userId == null || userId.trim().isEmpty) {
      throw const ReviewCuratorException(
        'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }
    return userId;
  }

  _ValidatedReviewPayload _validatePayload({
    required String warungId,
    required int score,
    required String portionSize,
    required String comment,
  }) {
    final trimmedWarungId = warungId.trim();
    if (trimmedWarungId.isEmpty) {
      throw const ReviewCuratorException('ID warung tidak valid.');
    }

    if (score < AppConstants.minRatingScore ||
        score > AppConstants.maxRatingScore) {
      throw const ReviewCuratorException(
        'Skor ulasan wajib berada di antara 1 sampai 10.',
      );
    }

    final trimmedPortion = portionSize.trim();
    if (!AppConstants.portionSizes.contains(trimmedPortion)) {
      throw const ReviewCuratorException(
        'Pilihan ukuran porsi tidak valid.',
      );
    }

    final trimmedComment = comment.trim();
    if (trimmedComment.isEmpty) {
      throw const ReviewCuratorException(
        'Komentar ulasan wajib diisi dan tidak boleh hanya spasi.',
      );
    }

    return _ValidatedReviewPayload(
      warungId: trimmedWarungId,
      score: score,
      tasteLabel: AppConstants.getRatingLabel(score),
      portionSize: trimmedPortion,
      comment: trimmedComment,
    );
  }

  ReviewCuratorException _mapPostgrestException(
    PostgrestException error, {
    required _ReviewMutationType mutationType,
  }) {
    final code = (error.code ?? '').trim();
    final message = error.message.toLowerCase();
    final details = (error.details?.toString() ?? '').toLowerCase();

    if (code == '23505' ||
        message.contains('unique_warung_user_review') ||
        message.contains('duplicate key') ||
        message.contains('unique constraint') ||
        details.contains('already exists')) {
      return const ReviewCuratorException(
        'Kamu sudah pernah mengulas warung ini (1 akun maksimal 1 ulasan per warung). Silakan perbarui ulasanmu.',
        isDuplicateReview: true,
      );
    }

    if (code == '42501' ||
        message.contains('row-level security') ||
        message.contains('permission denied')) {
      switch (mutationType) {
        case _ReviewMutationType.insert:
          return const ReviewCuratorException(
            'Ulasan hanya dapat dikirim pada warung yang sudah berstatus APPROVED.',
          );
        case _ReviewMutationType.update:
          return const ReviewCuratorException(
            'Akses ditolak oleh kebijakan keamanan (RLS). Kamu hanya dapat mengubah ulasan milikmu sendiri.',
          );
        case _ReviewMutationType.delete:
          return const ReviewCuratorException(
            'Akses ditolak oleh kebijakan keamanan (RLS). Kamu tidak dapat menghapus ulasan milik pengguna lain.',
          );
        case _ReviewMutationType.read:
          return const ReviewCuratorException(
            'Akses membaca ulasan ditolak. Pastikan kamu sudah login dan warung berstatus APPROVED.',
          );
      }
    }

    if (message.contains('chk_score_taste_label') ||
        message.contains('check constraint')) {
      return const ReviewCuratorException(
        'Skor atau ukuran porsi tidak sesuai aturan database. Periksa kembali inputmu.',
      );
    }

    if (code == '23503' || message.contains('foreign key')) {
      return const ReviewCuratorException(
        'Data warung atau profil pengguna tidak ditemukan di server.',
      );
    }

    return ReviewCuratorException(
      'Gagal memproses ulasan di server (${error.message}).',
    );
  }

  @override
  Future<bool> isCurrentUserKurator() async {
    final userId = _requireAuthenticatedUserId();
    try {
      final profile = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .maybeSingle();

      final role = (profile?['role'] ?? '').toString().trim().toUpperCase();
      return role == AppConstants.roleKurator.toUpperCase();
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus saat memverifikasi peran Kurator. Silakan coba lagi.',
      );
    } on PostgrestException catch (error) {
      throw _mapModerationPostgrestException(error);
    } catch (_) {
      throw const ReviewCuratorException(
        'Gagal memverifikasi peran Kurator. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<List<PendingWarungSubmission>> fetchPendingWarungs() async {
    _requireAuthenticatedUserId();
    await _ensureKuratorRole();

    try {
      final response = await _supabase
          .from('warungs')
          .select('*, warung_menus (*)')
          .eq('status', AppConstants.warungStatusPending)
          .order('created_at', ascending: true);

      return (response as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(PendingWarungSubmission.fromJson)
          .toList(growable: false);
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Antrean moderasi belum dapat dimuat.',
      );
    } on PostgrestException catch (error) {
      throw _mapModerationPostgrestException(error);
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Gagal memuat antrean moderasi Kurator. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<void> moderateWarung({
    required String warungId,
    required String decisionStatus,
    required String halalStatus,
    int? priceMin,
    int? priceMax,
    String? curatorNote,
  }) async {
    final userId = _requireAuthenticatedUserId();
    await _ensureKuratorRole();

    final trimmedWarungId = warungId.trim();
    if (trimmedWarungId.isEmpty) {
      throw const ReviewCuratorException('ID pengajuan warung tidak valid.');
    }

    final normalizedDecision = decisionStatus.trim().toUpperCase();
    if (normalizedDecision != AppConstants.warungStatusApproved &&
        normalizedDecision != AppConstants.warungStatusRejected) {
      throw const ReviewCuratorException('Keputusan moderasi tidak valid.');
    }

    final trimmedNote = (curatorNote ?? '').trim();
    if (normalizedDecision == AppConstants.warungStatusRejected &&
        trimmedNote.isEmpty) {
      throw const ReviewCuratorException(
        'Catatan kurator wajib diisi saat menolak pengajuan warung.',
      );
    }

    var resolvedHalal = halalStatus.trim().toUpperCase();
    if (resolvedHalal != AppConstants.halalStatusHalal &&
        resolvedHalal != AppConstants.halalStatusNonHalal) {
      throw const ReviewCuratorException('Status kehalalan tidak valid.');
    }

    if (priceMin != null && priceMin <= 0) {
      throw const ReviewCuratorException(
        'Harga minimum harus lebih besar dari Rp0.',
      );
    }
    if (priceMin != null && priceMax != null && priceMax < priceMin) {
      throw const ReviewCuratorException(
        'Harga maksimum tidak boleh lebih kecil dari harga minimum.',
      );
    }

    try {
      // Verifikasi ulang menu warung untuk menegakkan aturan Babi -> NON_HALAL.
      final menuRows = await _supabase
          .from('warung_menus')
          .select('food_type')
          .eq('warung_id', trimmedWarungId);

      final hasPorkMenu = (menuRows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .any(
            (row) =>
                (row['food_type'] ?? '').toString().trim().toLowerCase() ==
                'babi',
          );

      if (hasPorkMenu) {
        resolvedHalal = AppConstants.halalStatusNonHalal;
      }

      final updatePayload = <String, dynamic>{
        'status': normalizedDecision,
        'halal_status': resolvedHalal,
        'verified_by': userId,
        'curator_note': trimmedNote.isEmpty ? null : trimmedNote,
        'price_min': ?priceMin,
        'price_max': ?priceMax,
      };

      final updated = await _supabase
          .from('warungs')
          .update(updatePayload)
          .eq('id', trimmedWarungId)
          .select('id')
          .maybeSingle();

      if (updated == null) {
        throw const ReviewCuratorException(
          'Akses ditolak oleh kebijakan keamanan (RLS) atau pengajuan warung sudah diproses.',
          isRlsDenied: true,
        );
      }
    } on SocketException {
      throw const ReviewCuratorException(
        'Koneksi internet terputus. Keputusan moderasi belum tersimpan.',
      );
    } on PostgrestException catch (error) {
      throw _mapModerationPostgrestException(error);
    } on ReviewCuratorException {
      rethrow;
    } catch (_) {
      throw const ReviewCuratorException(
        'Terjadi kendala saat menyimpan keputusan moderasi. Silakan coba lagi.',
      );
    }
  }

  Future<void> _ensureKuratorRole() async {
    final isKurator = await isCurrentUserKurator();
    if (!isKurator) {
      throw const ReviewCuratorException(
        'Akses ditolak (RLS): Hanya akun dengan peran KURATOR yang dapat mengakses atau memproses Dashboard Moderasi.',
        isRlsDenied: true,
      );
    }
  }

  ReviewCuratorException _mapModerationPostgrestException(
    PostgrestException error,
  ) {
    final code = (error.code ?? '').trim();
    final message = error.message.toLowerCase();

    if (code == '42501' ||
        message.contains('row-level security') ||
        message.contains('permission denied') ||
        message.contains('is_kurator')) {
      return const ReviewCuratorException(
        'Akses ditolak oleh kebijakan RLS Supabase: Hanya akun KURATOR yang diizinkan memverifikasi atau mengubah status warung.',
        isRlsDenied: true,
      );
    }

    if (message.contains('check constraint')) {
      return const ReviewCuratorException(
        'Data status, kehalalan, atau harga warung tidak sesuai aturan database.',
      );
    }

    return ReviewCuratorException(
      'Gagal memproses moderasi di server (${error.message}).',
    );
  }
}

enum _ReviewMutationType { read, insert, update, delete }

class _ValidatedReviewPayload {
  const _ValidatedReviewPayload({
    required this.warungId,
    required this.score,
    required this.tasteLabel,
    required this.portionSize,
    required this.comment,
  });

  final String warungId;
  final int score;
  final String tasteLabel;
  final String portionSize;
  final String comment;
}

int _parseScore(dynamic value) {
  final parsed = value is int
      ? value
      : (value is num ? value.toInt() : int.tryParse(value?.toString() ?? ''));
  if (parsed == null) {
    return AppConstants.minRatingScore;
  }
  return parsed.clamp(AppConstants.minRatingScore, AppConstants.maxRatingScore);
}

int _parseIntValue(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double? _parseDoubleValue(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value.toString());
}
