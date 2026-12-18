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

  // State TASK-14 (Daftar Ulasan Warung)
  String _reviewsWarungId = '';
  String _reviewsWarungName = '';
  List<WarungReview> _reviews = const <WarungReview>[];
  ReviewSortOrder _sortOrder = ReviewSortOrder.newest;
  bool _isLoadingReviews = false;
  bool _hasLoadedReviews = false;
  String? _reviewsErrorMessage;
  String? _deletingReviewId;
  String? _deleteErrorMessage;
  String? _reviewsActionMessage;
  String? _sortValidationError;

  // State TASK-15 (Dashboard Moderasi Kurator RLS)
  List<PendingWarungSubmission> _pendingWarungs =
      const <PendingWarungSubmission>[];
  bool _isLoadingModeration = false;
  bool _hasLoadedModeration = false;
  bool _isCuratorAuthorized = true;
  String? _moderationErrorMessage;
  String? _moderatingWarungId;
  String? _moderationActionError;
  String? _moderationActionMessage;
  final Map<String, String> _draftHalalOverrides = <String, String>{};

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

  /// ID pengguna yang sedang aktif pada sesi autentikasi saat ini.
  String? get currentUserId => _repository.currentUserId;

  /// ID warung yang ulasannya sedang ditampilkan pada Screen 14 (`TASK-14`).
  String get reviewsWarungId => _reviewsWarungId;

  /// Nama warung pada Screen 14 (`TASK-14`).
  String get reviewsWarungName => _reviewsWarungName;

  /// Daftar ulasan yang sudah terurut sesuai [sortOrder] aktif.
  List<WarungReview> get reviews => _sortReviews(_reviews, _sortOrder);

  /// Urutan pengurutan ulasan aktif (`Terbaru`, `Skor Tertinggi`, `Skor Terendah`).
  ReviewSortOrder get sortOrder => _sortOrder;

  /// Status loading saat memuat daftar ulasan warung.
  bool get isLoadingReviews => _isLoadingReviews;

  /// Bernilai `true` setelah daftar ulasan selesai dimuat minimal sekali.
  bool get hasLoadedReviews => _hasLoadedReviews;

  /// Pesan error ramah pengguna saat gagal memuat daftar ulasan.
  String? get reviewsErrorMessage => _reviewsErrorMessage;

  /// ID ulasan yang sedang dalam proses penghapusan.
  String? get deletingReviewId => _deletingReviewId;

  /// Bernilai `true` saat proses hapus ulasan sedang berjalan.
  bool get isDeletingReview => _deletingReviewId != null;

  /// Pesan error ramah pengguna bila penghapusan ulasan gagal (termasuk RLS).
  String? get deleteErrorMessage => _deleteErrorMessage;

  /// Pesan sukses aksi pada daftar ulasan (mis. ulasan berhasil dihapus).
  String? get reviewsActionMessage => _reviewsActionMessage;

  /// Pesan validasi pilihan filter/pengurutan ulasan.
  String? get sortValidationError => _sortValidationError;

  /// Jumlah total ulasan pada warung yang sedang dilihat.
  int get reviewCount => _reviews.length;

  /// Rata-rata skor `1–10` dari seluruh ulasan warung, atau `null` bila kosong.
  double? get averageReviewScore {
    if (_reviews.isEmpty) {
      return null;
    }
    final total = _reviews.fold<int>(0, (sum, item) => sum + item.score);
    return total / _reviews.length;
  }

  /// Label rasa otomatis dari rata-rata skor ulasan warung.
  String? get averageReviewTasteLabel {
    final avg = averageReviewScore;
    if (avg == null) {
      return null;
    }
    final rounded = avg.round().clamp(
          AppConstants.minRatingScore,
          AppConstants.maxRatingScore,
        );
    return AppConstants.getRatingLabel(rounded);
  }

  /// Ukuran porsi yang paling dominan disebut oleh anak kos.
  String? get dominantPortionSize {
    if (_reviews.isEmpty) {
      return null;
    }
    final counts = <String, int>{};
    for (final review in _reviews) {
      final portion = review.portionSize.trim();
      if (portion.isNotEmpty) {
        counts[portion] = (counts[portion] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) {
      return null;
    }
    return counts.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
  }

  /// Bernilai `true` bila pengguna aktif sudah memiliki ulasan di daftar saat ini.
  bool get hasUserReviewed => _reviews.any(isOwnReview);

  /// Menentukan apakah [review] merupakan ulasan milik pengguna yang sedang login.
  bool isOwnReview(WarungReview review) {
    final uid = _repository.currentUserId?.trim();
    if (uid == null || uid.isEmpty) {
      return false;
    }
    return review.userId.trim() == uid;
  }

  /// Daftar antrean pengajuan warung berstatus `PENDING` untuk Kurator (`TASK-15`).
  List<PendingWarungSubmission> get pendingWarungs => _pendingWarungs;

  /// Status loading saat memuat antrean moderasi Kurator.
  bool get isLoadingModeration => _isLoadingModeration;

  /// Bernilai `true` setelah antrean moderasi selesai diperiksa minimal sekali.
  bool get hasLoadedModeration => _hasLoadedModeration;

  /// Bernilai `false` apabila akun saat ini bukan `KURATOR` atau ditolak RLS.
  bool get isCuratorAuthorized => _isCuratorAuthorized;

  /// Pesan error ramah pengguna saat memuat antrean moderasi / penolakan RLS.
  String? get moderationErrorMessage => _moderationErrorMessage;

  /// ID warung yang sedang diproses keputusan Approve/Reject-nya.
  String? get moderatingWarungId => _moderatingWarungId;

  /// Bernilai `true` saat proses simpan keputusan moderasi sedang berlangsung.
  bool get isModerating => _moderatingWarungId != null;

  /// Pesan error ramah pengguna saat aksi Approve/Reject gagal.
  String? get moderationActionError => _moderationActionError;

  /// Pesan sukses setelah aksi Approve/Reject berhasil disimpan.
  String? get moderationActionMessage => _moderationActionMessage;

  /// Status kehalalan efektif untuk [warung] pada form moderasi Kurator
  /// (terkunci `NON_HALAL` otomatis bila ada menu berjenis `Babi`).
  String effectiveHalalStatusFor(PendingWarungSubmission warung) {
    if (warung.containsPork) {
      return AppConstants.halalStatusNonHalal;
    }
    return _draftHalalOverrides[warung.id] ?? warung.effectiveHalalStatus;
  }

  /// Bernilai `true` jika status kehalalan [warung] terkunci karena menu `Babi`.
  bool isHalalLockedFor(PendingWarungSubmission warung) => warung.containsPork;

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

  /// Validasi pilihan filter pengurutan ulasan pada Screen 14 (`TASK-14`).
  String? validateSortOrder(ReviewSortOrder? order) {
    if (order == null || !ReviewSortOrder.values.contains(order)) {
      return 'Pilihan urutan ulasan tidak valid.';
    }
    return null;
  }

  /// Memuat seluruh ulasan anak kos untuk [warungId] pada Screen 14 (`TASK-14`).
  Future<void> loadWarungReviews({
    required String warungId,
    required String warungName,
    ReviewSortOrder? sortOrder,
  }) async {
    final trimmedWarungId = warungId.trim();
    final trimmedWarungName = warungName.trim();

    _reviewsWarungId = trimmedWarungId;
    _reviewsWarungName =
        trimmedWarungName.isEmpty ? 'Warung Pilihan' : trimmedWarungName;
    _reviewsErrorMessage = null;
    _deleteErrorMessage = null;
    _reviewsActionMessage = null;
    _sortValidationError = null;

    if (sortOrder != null) {
      final sortError = validateSortOrder(sortOrder);
      if (sortError != null) {
        _sortValidationError = sortError;
        notifyListeners();
        return;
      }
      _sortOrder = sortOrder;
    }

    if (trimmedWarungId.isEmpty) {
      _reviews = const <WarungReview>[];
      _reviewsErrorMessage =
          'ID warung tidak valid. Kembali ke halaman sebelumnya lalu pilih warung lagi.';
      _hasLoadedReviews = true;
      notifyListeners();
      return;
    }

    _isLoadingReviews = true;
    notifyListeners();

    try {
      final fetched = await _repository.fetchWarungReviews(
        trimmedWarungId,
        sortOrder: _sortOrder,
      );
      _reviews = List<WarungReview>.unmodifiable(
        _sortReviews(fetched, _sortOrder),
      );
    } on ReviewCuratorException catch (error) {
      _reviewsErrorMessage = error.message;
    } catch (_) {
      _reviewsErrorMessage =
          'Gagal memuat daftar ulasan. Periksa koneksi internet lalu coba lagi.';
    } finally {
      _isLoadingReviews = false;
      _hasLoadedReviews = true;
      notifyListeners();
    }
  }

  /// Mengubah urutan ulasan (Terbaru, Skor Tertinggi, Skor Terendah) beserta
  /// validasi filter dan sinkronisasi data.
  Future<void> changeSortOrder(ReviewSortOrder? newOrder) async {
    final validationError = validateSortOrder(newOrder);
    if (validationError != null) {
      _sortValidationError = validationError;
      notifyListeners();
      return;
    }

    final targetOrder = newOrder!;
    _sortValidationError = null;

    if (targetOrder == _sortOrder && _hasLoadedReviews) {
      return;
    }

    _sortOrder = targetOrder;
    if (_reviewsWarungId.isEmpty) {
      notifyListeners();
      return;
    }

    await loadWarungReviews(
      warungId: _reviewsWarungId,
      warungName: _reviewsWarungName,
      sortOrder: targetOrder,
    );
  }

  /// Menghapus ulasan milik pengguna sendiri dengan perlindungan RLS server.
  Future<bool> deleteOwnReview(WarungReview review) async {
    if (_deletingReviewId != null) {
      return false;
    }

    final trimmedReviewId = review.id.trim();
    final trimmedWarungId = _reviewsWarungId.trim().isNotEmpty
        ? _reviewsWarungId.trim()
        : review.warungId.trim();

    if (trimmedReviewId.isEmpty || trimmedWarungId.isEmpty) {
      _deleteErrorMessage = 'Data ulasan tidak valid untuk dihapus.';
      notifyListeners();
      return false;
    }

    _deletingReviewId = trimmedReviewId;
    _deleteErrorMessage = null;
    _reviewsActionMessage = null;
    notifyListeners();

    try {
      await _repository.deleteReview(
        reviewId: trimmedReviewId,
        warungId: trimmedWarungId,
      );
      _reviews = List<WarungReview>.unmodifiable(
        _reviews.where((item) => item.id != trimmedReviewId),
      );
      _reviewsActionMessage = 'Ulasanmu berhasil dihapus.';
      return true;
    } on ReviewCuratorException catch (error) {
      _deleteErrorMessage = error.message;
      return false;
    } catch (_) {
      _deleteErrorMessage =
          'Gagal menghapus ulasan. Periksa koneksi internet lalu coba lagi.';
      return false;
    } finally {
      _deletingReviewId = null;
      notifyListeners();
    }
  }

  /// Menghapus pesan feedback aksi daftar ulasan setelah ditangani UI.
  void clearReviewsFeedback() {
    if (_deleteErrorMessage == null && _reviewsActionMessage == null) {
      return;
    }
    _deleteErrorMessage = null;
    _reviewsActionMessage = null;
    notifyListeners();
  }

  List<WarungReview> _sortReviews(
    List<WarungReview> source,
    ReviewSortOrder order,
  ) {
    final copy = List<WarungReview>.from(source);
    copy.sort((a, b) {
      switch (order) {
        case ReviewSortOrder.newest:
          return _compareCreatedAtDesc(a.createdAt, b.createdAt);
        case ReviewSortOrder.highestScore:
          final scoreDiff = b.score.compareTo(a.score);
          if (scoreDiff != 0) {
            return scoreDiff;
          }
          return _compareCreatedAtDesc(a.createdAt, b.createdAt);
        case ReviewSortOrder.lowestScore:
          final scoreDiff = a.score.compareTo(b.score);
          if (scoreDiff != 0) {
            return scoreDiff;
          }
          return _compareCreatedAtDesc(a.createdAt, b.createdAt);
      }
    });
    return copy;
  }

  int _compareCreatedAtDesc(DateTime? a, DateTime? b) {
    if (a == null && b == null) {
      return 0;
    }
    if (a == null) {
      return 1;
    }
    if (b == null) {
      return -1;
    }
    return b.compareTo(a);
  }

  /// Memuat antrean warung berstatus `PENDING` khusus peran `KURATOR` (`TASK-15`).
  Future<void> loadModerationQueue() async {
    _isLoadingModeration = true;
    _moderationErrorMessage = null;
    _moderationActionError = null;
    _moderationActionMessage = null;
    notifyListeners();

    try {
      final isKurator = await _repository.isCurrentUserKurator();
      if (!isKurator) {
        _isCuratorAuthorized = false;
        _pendingWarungs = const <PendingWarungSubmission>[];
        _moderationErrorMessage =
            'Akses ditolak (RLS): Dashboard Moderasi hanya dapat dibuka oleh akun dengan peran KURATOR.';
        return;
      }

      _isCuratorAuthorized = true;
      final queue = await _repository.fetchPendingWarungs();
      _pendingWarungs = List<PendingWarungSubmission>.unmodifiable(queue);

      // Sinkronkan draft override hanya untuk warung yang masih di antrean.
      final activeIds = queue.map((w) => w.id).toSet();
      _draftHalalOverrides.removeWhere((key, _) => !activeIds.contains(key));
      for (final warung in queue) {
        if (warung.containsPork) {
          _draftHalalOverrides[warung.id] = AppConstants.halalStatusNonHalal;
        }
      }
    } on ReviewCuratorException catch (error) {
      if (error.isRlsDenied) {
        _isCuratorAuthorized = false;
        _pendingWarungs = const <PendingWarungSubmission>[];
      }
      _moderationErrorMessage = error.message;
    } catch (_) {
      _moderationErrorMessage =
          'Gagal memuat antrean moderasi Kurator. Periksa koneksi internet lalu coba lagi.';
    } finally {
      _isLoadingModeration = false;
      _hasLoadedModeration = true;
      notifyListeners();
    }
  }

  /// Mengubah pilihan status `HALAL` / `NON_HALAL` saat verifikasi Kurator.
  /// Menolak perubahan ke `HALAL` apabila warung memiliki menu berjenis `Babi`.
  void setDraftHalalStatus(PendingWarungSubmission warung, String newStatus) {
    if (warung.containsPork) {
      _draftHalalOverrides[warung.id] = AppConstants.halalStatusNonHalal;
      _moderationActionError =
          'Warung "${warung.name}" memiliki menu berjenis Babi sehingga status wajib terkunci NON_HALAL.';
      notifyListeners();
      return;
    }

    if (newStatus != AppConstants.halalStatusHalal &&
        newStatus != AppConstants.halalStatusNonHalal) {
      return;
    }

    _draftHalalOverrides[warung.id] = newStatus;
    _moderationActionError = null;
    _moderationActionMessage = null;
    notifyListeners();
  }

  /// Validasi rentang harga kewajaran yang diperiksa Kurator.
  String? validatePricePair(String minText, String maxText) {
    final minVal = int.tryParse(minText.trim());
    final maxVal = int.tryParse(maxText.trim());
    if (minVal == null || minVal <= 0) {
      return 'Harga minimum wajib berupa angka lebih dari 0.';
    }
    if (maxVal == null || maxVal < minVal) {
      return 'Harga maksimum wajib >= harga minimum.';
    }
    return null;
  }

  /// Validasi catatan kurator (`curator_note` wajib diisi saat Reject).
  String? validateCuratorNote(String? note, {required bool isReject}) {
    if (isReject && (note == null || note.trim().isEmpty)) {
      return 'Catatan kurator wajib diisi saat menolak pengajuan warung (tidak boleh kosong atau hanya spasi).';
    }
    return null;
  }

  /// Menyetujui pengajuan warung (`APPROVED`) beserta status halal & harga terverifikasi.
  Future<bool> approveWarung({
    required PendingWarungSubmission warung,
    required String minPriceText,
    required String maxPriceText,
    String? curatorNote,
  }) async {
    if (_moderatingWarungId != null) {
      return false;
    }

    final priceError = validatePricePair(minPriceText, maxPriceText);
    if (priceError != null) {
      _moderationActionError = priceError;
      notifyListeners();
      return false;
    }

    final parsedMin = int.parse(minPriceText.trim());
    final parsedMax = int.parse(maxPriceText.trim());
    final resolvedHalal = effectiveHalalStatusFor(warung);

    return _executeModerationDecision(
      warung: warung,
      decisionStatus: AppConstants.warungStatusApproved,
      halalStatus: resolvedHalal,
      priceMin: parsedMin,
      priceMax: parsedMax,
      curatorNote: curatorNote,
      successMessage:
          'Warung "${warung.name}" disetujui (APPROVED) dan kini tampil di Katalog.',
    );
  }

  /// Menolak pengajuan warung (`REJECTED`) dengan `curator_note` wajib.
  Future<bool> rejectWarung({
    required PendingWarungSubmission warung,
    required String curatorNote,
    String? minPriceText,
    String? maxPriceText,
  }) async {
    if (_moderatingWarungId != null) {
      return false;
    }

    final noteError = validateCuratorNote(curatorNote, isReject: true);
    if (noteError != null) {
      _moderationActionError = noteError;
      notifyListeners();
      return false;
    }

    int? parsedMin;
    int? parsedMax;
    if (minPriceText != null &&
        maxPriceText != null &&
        minPriceText.trim().isNotEmpty &&
        maxPriceText.trim().isNotEmpty) {
      final priceError = validatePricePair(minPriceText, maxPriceText);
      if (priceError != null) {
        _moderationActionError = priceError;
        notifyListeners();
        return false;
      }
      parsedMin = int.parse(minPriceText.trim());
      parsedMax = int.parse(maxPriceText.trim());
    }

    final resolvedHalal = effectiveHalalStatusFor(warung);

    return _executeModerationDecision(
      warung: warung,
      decisionStatus: AppConstants.warungStatusRejected,
      halalStatus: resolvedHalal,
      priceMin: parsedMin,
      priceMax: parsedMax,
      curatorNote: curatorNote.trim(),
      successMessage:
          'Pengajuan "${warung.name}" ditolak (REJECTED) beserta catatan perbaikan.',
    );
  }

  Future<bool> _executeModerationDecision({
    required PendingWarungSubmission warung,
    required String decisionStatus,
    required String halalStatus,
    int? priceMin,
    int? priceMax,
    String? curatorNote,
    required String successMessage,
  }) async {
    _moderatingWarungId = warung.id;
    _moderationActionError = null;
    _moderationActionMessage = null;
    notifyListeners();

    try {
      await _repository.moderateWarung(
        warungId: warung.id,
        decisionStatus: decisionStatus,
        halalStatus: halalStatus,
        priceMin: priceMin,
        priceMax: priceMax,
        curatorNote: curatorNote,
      );

      _pendingWarungs = List<PendingWarungSubmission>.unmodifiable(
        _pendingWarungs.where((item) => item.id != warung.id),
      );
      _draftHalalOverrides.remove(warung.id);
      _moderationActionMessage = successMessage;
      return true;
    } on ReviewCuratorException catch (error) {
      if (error.isRlsDenied) {
        _isCuratorAuthorized = false;
        _moderationErrorMessage = error.message;
      }
      _moderationActionError = error.message;
      return false;
    } catch (_) {
      _moderationActionError =
          'Gagal memproses keputusan moderasi. Periksa koneksi internet lalu coba lagi.';
      return false;
    } finally {
      _moderatingWarungId = null;
      notifyListeners();
    }
  }
}
