import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../data/review_curator_repository.dart';

/// Provider manajemen state untuk fitur ulasan anak kos & kurator
/// (`lib/features/review_curator/`).
///
/// Menjembatani Screen dengan kontrak [ReviewCuratorRepository] (Dependency
/// Injection melalui constructor agar mendukung *fake repository* saat test).
class ReviewCuratorProvider extends ChangeNotifier {
  ReviewCuratorProvider({ReviewCuratorRepository? repository})
      : _repository = repository ?? SupabaseReviewCuratorRepository();

  final ReviewCuratorRepository _repository;

  String _warungId = '';
  String _warungName = '';
  WarungReview? _existingReview;
  int? _selectedScore;
  String? _selectedPortionSize;

  bool _isLoadingInitial = false;
  bool _isSubmitting = false;
  bool _hasLoadedInitial = false;
  String? _loadErrorMessage;
  String? _submitErrorMessage;
  String? _successMessage;

  /// ID warung yang sedang diulas pada form.
  String get warungId => _warungId;

  /// Nama warung yang ditampilkan pada header form ulasan.
  String get warungName => _warungName;

  /// Ulasan lama milik pengguna jika sudah pernah mengulas warung ini.
  WarungReview? get existingReview => _existingReview;

  /// Bernilai `true` bila form berada dalam mode "Perbarui Ulasan"
  /// (`UNIQUE(warung_id, user_id)` sudah terpenuhi sebelumnya).
  bool get isEditMode => _existingReview != null;

  /// Skor rasa yang sedang dipilih (`1–10`), atau `null` pada initial state.
  int? get selectedScore => _selectedScore;

  /// Label rasa otomatis sesuai skor terpilih (`Enak`, `Lumayan`, `Kurang Enak`, `Busuk`),
  /// atau `null` jika skor belum dipilih.
  String? get currentTasteLabel {
    final score = _selectedScore;
    if (score == null ||
        score < AppConstants.minRatingScore ||
        score > AppConstants.maxRatingScore) {
      return null;
    }
    return AppConstants.getRatingLabel(score);
  }

  /// Ukuran porsi yang sedang dipilih (`Porsi Kuli/Banyak`, `Pas`, `Sedikit`).
  String? get selectedPortionSize => _selectedPortionSize;

  /// Status loading saat memeriksa ulasan user sebelumnya di Supabase.
  bool get isLoadingInitial => _isLoadingInitial;

  /// Status loading saat mengirim atau memperbarui ulasan ke Supabase.
  bool get isSubmitting => _isSubmitting;

  /// Bernilai `true` setelah proses pemeriksaan awal selesai dijalankan.
  bool get hasLoadedInitial => _hasLoadedInitial;

  /// Pesan error ramah pengguna bila pemeriksaan ulasan awal gagal.
  String? get loadErrorMessage => _loadErrorMessage;

  /// Pesan error ramah pengguna bila pengiriman/pembaruan ulasan gagal.
  String? get submitErrorMessage => _submitErrorMessage;

  /// Pesan sukses setelah ulasan berhasil dikirim atau diperbarui.
  String? get successMessage => _successMessage;

  /// Memuat status ulasan pengguna saat halaman dibuka untuk menegakkan aturan
  /// anti-spam `UNIQUE(warung_id, user_id)`.
  Future<void> initializeReviewForm({
    required String warungId,
    required String warungName,
  }) async {
    final trimmedWarungId = warungId.trim();
    final trimmedWarungName = warungName.trim();

    _warungId = trimmedWarungId;
    _warungName =
        trimmedWarungName.isEmpty ? 'Warung Pilihan' : trimmedWarungName;
    _existingReview = null;
    _selectedScore = null;
    _selectedPortionSize = null;
    _loadErrorMessage = null;
    _submitErrorMessage = null;
    _successMessage = null;
    _hasLoadedInitial = false;

    if (trimmedWarungId.isEmpty) {
      _loadErrorMessage =
          'Data warung tidak valid. Kembali ke halaman sebelumnya lalu pilih warung lagi.';
      _hasLoadedInitial = true;
      notifyListeners();
      return;
    }

    _isLoadingInitial = true;
    notifyListeners();

    try {
      final existing =
          await _repository.fetchUserReviewForWarung(trimmedWarungId);
      _existingReview = existing;
      if (existing != null) {
        _selectedScore = existing.score;
        if (AppConstants.portionSizes.contains(existing.portionSize)) {
          _selectedPortionSize = existing.portionSize;
        }
      }
    } on ReviewCuratorException catch (error) {
      _loadErrorMessage = error.message;
    } catch (_) {
      _loadErrorMessage =
          'Gagal memeriksa riwayat ulasanmu. Periksa koneksi internet lalu coba lagi.';
    } finally {
      _isLoadingInitial = false;
      _hasLoadedInitial = true;
      notifyListeners();
    }
  }

  /// Memilih skor `1–10` dan otomatis memperbarui [currentTasteLabel].
  void selectScore(int score) {
    if (score < AppConstants.minRatingScore ||
        score > AppConstants.maxRatingScore) {
      return;
    }
    _selectedScore = score;
    _submitErrorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// Memilih ukuran porsi dari daftar resmi [AppConstants.portionSizes].
  void selectPortionSize(String portionSize) {
    if (!AppConstants.portionSizes.contains(portionSize)) {
      return;
    }
    _selectedPortionSize = portionSize;
    _submitErrorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// Validasi pilihan skor `1–10`.
  String? validateScore() {
    final score = _selectedScore;
    if (score == null ||
        score < AppConstants.minRatingScore ||
        score > AppConstants.maxRatingScore) {
      return 'Pilih skor rasa antara 1 sampai 10 terlebih dahulu.';
    }
    return null;
  }

  /// Validasi pilihan ukuran porsi.
  String? validatePortionSize() {
    final portion = _selectedPortionSize;
    if (portion == null || !AppConstants.portionSizes.contains(portion)) {
      return 'Pilih ukuran porsi makanan terlebih dahulu.';
    }
    return null;
  }

  /// Validasi komentar ulasan agar tidak kosong atau hanya spasi.
  String? validateComment(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Komentar ulasan wajib diisi dan tidak boleh hanya spasi.';
    }
    return null;
  }

  /// Mengirim ulasan baru atau memperbarui ulasan lama sesuai [isEditMode].
  Future<WarungReview?> submitReview({
    required String warungId,
    required String comment,
  }) async {
    final trimmedWarungId = warungId.trim();
    if (trimmedWarungId.isEmpty) {
      _submitErrorMessage = 'ID warung tidak valid.';
      notifyListeners();
      return null;
    }

    final scoreError = validateScore();
    if (scoreError != null) {
      _submitErrorMessage = scoreError;
      notifyListeners();
      return null;
    }

    final portionError = validatePortionSize();
    if (portionError != null) {
      _submitErrorMessage = portionError;
      notifyListeners();
      return null;
    }

    final commentError = validateComment(comment);
    if (commentError != null) {
      _submitErrorMessage = commentError;
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _submitErrorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final score = _selectedScore!;
      final portionSize = _selectedPortionSize!;
      final trimmedComment = comment.trim();

      final WarungReview savedReview;
      if (_existingReview != null) {
        savedReview = await _repository.updateReview(
          reviewId: _existingReview!.id,
          warungId: trimmedWarungId,
          score: score,
          portionSize: portionSize,
          comment: trimmedComment,
        );
        _successMessage = 'Ulasan kamu berhasil diperbarui!';
      } else {
        savedReview = await _repository.createReview(
          warungId: trimmedWarungId,
          score: score,
          portionSize: portionSize,
          comment: trimmedComment,
        );
        _successMessage = 'Ulasan anak kos berhasil dikirim!';
      }

      _existingReview = savedReview;
      return savedReview;
    } on ReviewCuratorException catch (error) {
      if (error.isDuplicateReview) {
        // Sinkronkan otomatis ke mode Perbarui Ulasan jika database menolak duplikasi.
        try {
          final existing =
              await _repository.fetchUserReviewForWarung(trimmedWarungId);
          if (existing != null) {
            _existingReview = existing;
          }
        } catch (_) {
          // Pertahankan pesan error ramah dari repository bila fetch ulang gagal.
        }
      }
      _submitErrorMessage = error.message;
      return null;
    } catch (_) {
      _submitErrorMessage =
          'Gagal menyimpan ulasan. Periksa koneksi internet lalu coba lagi.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Menghapus pesan error/sukses pengiriman setelah ditangani oleh UI.
  void clearSubmitFeedback() {
    if (_submitErrorMessage == null && _successMessage == null) {
      return;
    }
    _submitErrorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
