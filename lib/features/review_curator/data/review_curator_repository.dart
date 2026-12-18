import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';

/// Pengecualian terstruktur untuk modul ulasan anak kos & kurator agar pesan
/// kesalahan ke pengguna selalu jelas dan ramah.
class ReviewCuratorException implements Exception {
  const ReviewCuratorException(
    this.message, {
    this.isDuplicateReview = false,
  });

  final String message;

  /// Bernilai `true` apabila error dipicu oleh constraint `UNIQUE(warung_id, user_id)`.
  final bool isDuplicateReview;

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
