import 'package:flutter/foundation.dart';

import '../data/warung_catalog_repository.dart';

/// Provider manajemen state untuk fitur katalog warung (`lib/features/warung_catalog/`).
///
/// Menjembatani Screen 7, 8, dan 9 dengan kontrak [WarungCatalogRepository]
/// (mendukung Dependency Injection untuk automated test memakai fake repository).
class WarungCatalogProvider extends ChangeNotifier {
  WarungCatalogProvider({WarungCatalogRepository? repository})
      : _repository = repository ?? SupabaseWarungCatalogRepository();

  static const int maxSearchQueryLength = 60;

  final WarungCatalogRepository _repository;

  List<WarungCatalogItem> _allApprovedWarungs = const <WarungCatalogItem>[];
  List<WarungCatalogItem>? _serverFilteredWarungs;

  bool _isLoading = false;
  bool _isApplyingFilter = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  String? _filterErrorMessage;

  String _searchQuery = '';
  String? _searchValidationError;

  int? _budgetMaxPerMeal;
  bool _isBudgetMatcherActive = false;

  WarungFilterCriteria _activeFilter = WarungFilterCriteria.empty;

  WarungCatalogItem? _selectedWarung;
  bool _isLoadingDetail = false;
  String? _detailErrorMessage;
  bool _isDetailNotFound = false;

  /// Status proses pemuatan data katalog utama dari Supabase.
  bool get isLoading => _isLoading;

  /// Status proses penerapan query filter berlapis di Screen 8.
  bool get isApplyingFilter => _isApplyingFilter;

  /// Bernilai `true` jika pemuatan pertama sudah pernah selesai dijalankan.
  bool get hasLoadedOnce => _hasLoadedOnce;

  /// Pesan error ramah pengguna apabila pengambilan katalog utama gagal.
  String? get errorMessage => _errorMessage;

  /// Pesan error ramah pengguna apabila penerapan query filter berlapis gagal.
  String? get filterErrorMessage => _filterErrorMessage;

  /// Kata kunci pencarian aktif yang sudah di-trim.
  String get searchQuery => _searchQuery;

  /// Pesan validasi input pencarian apabila tidak memenuhi aturan.
  String? get searchValidationError => _searchValidationError;

  /// Batas harga per porsi (Rp) dari Smart Budget Matcher (bila tersedia).
  int? get budgetMaxPerMeal => _budgetMaxPerMeal;

  /// Menandakan apakah chip pintas Smart Budget Matcher sedang aktif.
  bool get isBudgetMatcherActive => _isBudgetMatcherActive;

  /// Kriteria filter berlapis yang sedang diterapkan (Halal, Harga, Kategori, Jenis).
  WarungFilterCriteria get activeFilter => _activeFilter;

  /// Jumlah kelompok filter berlapis yang aktif (untuk badge di Screen 7 & 8).
  int get activeFilterCount => _activeFilter.activeFilterCount;

  /// Jumlah seluruh warung terverifikasi (`APPROVED`) sebelum disaring.
  int get totalApprovedCount => _allApprovedWarungs.length;

  /// Menandakan apakah ada pencarian, Smart Budget Matcher, atau filter berlapis aktif.
  bool get hasActiveQuickFilters =>
      _searchQuery.isNotEmpty ||
      _isBudgetMatcherActive ||
      _activeFilter.hasAnyFilter;

  /// Data detail warung yang sedang dibuka pada Screen 9 (`TASK-09`).
  WarungCatalogItem? get selectedWarung => _selectedWarung;

  /// Status proses pemuatan detail warung (menu & ringkasan ulasan).
  bool get isLoadingDetail => _isLoadingDetail;

  /// Pesan error ramah pengguna apabila pemuatan detail warung gagal.
  String? get detailErrorMessage => _detailErrorMessage;

  /// Bernilai `true` bila `warungId` tidak ditemukan atau tidak berstatus `APPROVED`.
  bool get isDetailNotFound => _isDetailNotFound;

  /// Daftar warung `APPROVED` yang sudah tersaring oleh seluruh filter aktif.
  List<WarungCatalogItem> get warungs {
    final source = _activeFilter.hasAnyFilter && _serverFilteredWarungs != null
        ? _serverFilteredWarungs!
        : _allApprovedWarungs;

    return _applyLocalFilters(
      source,
      filter: _activeFilter,
      searchQuery: _searchQuery,
      budgetMaxPerMeal: _isBudgetMatcherActive ? _budgetMaxPerMeal : null,
    );
  }

  /// Menghitung pratinjau jumlah warung `APPROVED` yang cocok dengan [draftFilter]
  /// secara instan pada Screen 8 sebelum tombol Terapkan ditekan.
  int previewMatchingCount(WarungFilterCriteria draftFilter) {
    return _applyLocalFilters(
      _allApprovedWarungs,
      filter: draftFilter,
      searchQuery: _searchQuery,
      budgetMaxPerMeal: _isBudgetMatcherActive ? _budgetMaxPerMeal : null,
    ).length;
  }

  /// Validasi rentang harga pada Screen 8 (`price_min <= price_max` dan tidak negatif).
  String? validatePriceRange(int? minPrice, int? maxPrice) {
    if (minPrice != null && minPrice < 0) {
      return 'Harga minimal tidak boleh negatif.';
    }
    if (maxPrice != null && maxPrice < 0) {
      return 'Harga maksimal tidak boleh negatif.';
    }
    if (minPrice != null && maxPrice != null && minPrice > maxPrice) {
      return 'Harga minimal tidak boleh lebih besar dari harga maksimal.';
    }
    return null;
  }

  List<WarungCatalogItem> _applyLocalFilters(
    List<WarungCatalogItem> items, {
    required WarungFilterCriteria filter,
    required String searchQuery,
    required int? budgetMaxPerMeal,
  }) {
    final normalizedQuery = searchQuery.toLowerCase();

    return items.where((warung) {
      // Pastikan hanya warung APPROVED yang pernah ditampilkan di katalog publik.
      if (!warung.isApproved) {
        return false;
      }

      // Saring berdasarkan filter berlapis (Halal, rentang harga, kategori, jenis).
      if (filter.hasAnyFilter && !filter.matches(warung)) {
        return false;
      }

      // Saring berdasarkan batas harga Smart Budget Matcher bila chip aktif.
      if (budgetMaxPerMeal != null && warung.priceMin > budgetMaxPerMeal) {
        return false;
      }

      // Saring berdasarkan kata kunci nama warung, kawasan kos, patokan, atau menu.
      if (normalizedQuery.isNotEmpty) {
        final matchesName = warung.name.toLowerCase().contains(normalizedQuery);
        final matchesKosArea =
            (warung.kosArea ?? '').toLowerCase().contains(normalizedQuery);
        final matchesLandmark = warung.addressLandmark
            .toLowerCase()
            .contains(normalizedQuery);
        final matchesMenu = warung.menus.any(
          (menu) => menu.menuName.toLowerCase().contains(normalizedQuery),
        );

        if (!matchesName &&
            !matchesKosArea &&
            !matchesLandmark &&
            !matchesMenu) {
          return false;
        }
      }

      return true;
    }).toList(growable: false);
  }

  /// Memuat ulang daftar warung `APPROVED` dari repository.
  Future<void> loadApprovedWarungs() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchApprovedWarungs();
      _allApprovedWarungs = fetched
          .where((warung) => warung.isApproved)
          .toList(growable: false);
      _hasLoadedOnce = true;

      if (_activeFilter.hasAnyFilter) {
        final filtered = await _repository.fetchApprovedWarungs(
          filter: _activeFilter,
        );
        _serverFilteredWarungs = filtered
            .where((warung) => warung.isApproved)
            .toList(growable: false);
      } else {
        _serverFilteredWarungs = null;
      }
    } on WarungCatalogException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage =
          'Gagal memuat daftar warung terverifikasi. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menerapkan kriteria filter berlapis dari Screen 8 melalui [WarungCatalogRepository].
  ///
  /// Mengembalikan `true` bila validasi lolos dan query berhasil dieksekusi.
  Future<bool> applyFilter(WarungFilterCriteria criteria) async {
    final validationError = validatePriceRange(
      criteria.minPrice,
      criteria.maxPrice,
    );
    if (validationError != null) {
      _filterErrorMessage = validationError;
      notifyListeners();
      return false;
    }

    _isApplyingFilter = true;
    _filterErrorMessage = null;
    notifyListeners();

    try {
      if (!criteria.hasAnyFilter) {
        final fetched = await _repository.fetchApprovedWarungs();
        _allApprovedWarungs = fetched
            .where((warung) => warung.isApproved)
            .toList(growable: false);
        _serverFilteredWarungs = null;
        _activeFilter = WarungFilterCriteria.empty;
        _hasLoadedOnce = true;
        return true;
      }

      final filtered = await _repository.fetchApprovedWarungs(filter: criteria);
      _activeFilter = criteria;
      _serverFilteredWarungs = filtered
          .where((warung) => warung.isApproved)
          .toList(growable: false);
      _hasLoadedOnce = true;
      return true;
    } on WarungCatalogException catch (error) {
      _filterErrorMessage = error.message;
      return false;
    } catch (_) {
      _filterErrorMessage =
          'Gagal menerapkan filter warung. Periksa koneksi lalu coba lagi.';
      return false;
    } finally {
      _isApplyingFilter = false;
      notifyListeners();
    }
  }

  /// Menghapus pesan error filter pada Screen 8 saat pengguna mengubah pilihan.
  void clearFilterError() {
    if (_filterErrorMessage != null) {
      _filterErrorMessage = null;
      notifyListeners();
    }
  }

  /// Mereset filter berlapis (Halal, Harga, Kategori, Jenis) saja.
  void resetLayeredFilter() {
    _activeFilter = WarungFilterCriteria.empty;
    _serverFilteredWarungs = null;
    _filterErrorMessage = null;
    notifyListeners();
  }

  /// Memvalidasi dan memperbarui kata kunci pencarian secara langsung saat diketik.
  String? updateSearchQuery(String rawInput) {
    final trimmed = rawInput.trim();

    if (trimmed.length > maxSearchQueryLength) {
      _searchValidationError =
          'Kata kunci pencarian maksimal $maxSearchQueryLength karakter.';
      notifyListeners();
      return _searchValidationError;
    }

    _searchValidationError = null;
    _searchQuery = trimmed;
    notifyListeners();
    return null;
  }

  /// Validasi eksplisit ketika pengguna menekan tombol cari pada keyboard.
  String? submitSearchQuery(String rawInput) {
    if (rawInput.isNotEmpty && rawInput.trim().isEmpty) {
      _searchValidationError =
          'Kata kunci pencarian tidak boleh hanya berisi spasi kosong.';
      _searchQuery = '';
      notifyListeners();
      return _searchValidationError;
    }
    return updateSearchQuery(rawInput);
  }

  /// Menghapus kata kunci pencarian aktif beserta pesan validasinya.
  void clearSearch() {
    _searchQuery = '';
    _searchValidationError = null;
    notifyListeners();
  }

  /// Menyinkronkan batas harga per porsi dari fitur Smart Budget Matcher (Anggota 2).
  void syncBudgetLimit(int? maxPerMeal, {bool activateIfAvailable = false}) {
    final normalized = (maxPerMeal != null && maxPerMeal > 0)
        ? maxPerMeal
        : null;
    _budgetMaxPerMeal = normalized;

    if (normalized == null) {
      _isBudgetMatcherActive = false;
    } else if (activateIfAvailable) {
      _isBudgetMatcherActive = true;
    }

    notifyListeners();
  }

  /// Mengaktifkan atau menonaktifkan chip pintas Smart Budget Matcher.
  ///
  /// Mengembalikan `false` bila batas saldo per porsi belum diatur.
  bool toggleBudgetMatcher({int? fallbackMaxPerMeal}) {
    if (_budgetMaxPerMeal == null &&
        fallbackMaxPerMeal != null &&
        fallbackMaxPerMeal > 0) {
      _budgetMaxPerMeal = fallbackMaxPerMeal;
    }

    if (_budgetMaxPerMeal == null) {
      _isBudgetMatcherActive = false;
      notifyListeners();
      return false;
    }

    _isBudgetMatcherActive = !_isBudgetMatcherActive;
    notifyListeners();
    return true;
  }

  /// Mereset pencarian, chip Smart Budget Matcher, dan filter berlapis sekaligus.
  void resetQuickFilters() {
    _searchQuery = '';
    _searchValidationError = null;
    _isBudgetMatcherActive = false;
    _activeFilter = WarungFilterCriteria.empty;
    _serverFilteredWarungs = null;
    _filterErrorMessage = null;
    notifyListeners();
  }

  /// Memuat detail satu warung `APPROVED` (menu & ringkasan rating) untuk Screen 9.
  Future<void> loadWarungDetail(
    String warungId, {
    WarungCatalogItem? initialWarung,
  }) async {
    final trimmedId = warungId.trim();
    if (trimmedId.isEmpty) {
      _selectedWarung = null;
      _isLoadingDetail = false;
      _isDetailNotFound = false;
      _detailErrorMessage = 'ID warung tidak valid. Kembali ke beranda lalu pilih warung kembali.';
      notifyListeners();
      return;
    }

    _selectedWarung = initialWarung;
    _isLoadingDetail = true;
    _isDetailNotFound = false;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchWarungDetailById(trimmedId);
      if (fetched == null) {
        _selectedWarung = null;
        _isDetailNotFound = true;
        _detailErrorMessage =
            'Warung tidak ditemukan atau belum berstatus terverifikasi (APPROVED).';
      } else {
        _selectedWarung = fetched;
        _isDetailNotFound = false;
        _detailErrorMessage = null;
      }
    } on WarungCatalogException catch (error) {
      _detailErrorMessage = error.message;
    } catch (_) {
      _detailErrorMessage =
          'Gagal memuat detail warung. Periksa koneksi internet Anda lalu coba lagi.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  /// Membersihkan state detail warung saat keluar dari Screen 9.
  void clearSelectedWarung() {
    _selectedWarung = null;
    _isLoadingDetail = false;
    _isDetailNotFound = false;
    _detailErrorMessage = null;
    notifyListeners();
  }
}
