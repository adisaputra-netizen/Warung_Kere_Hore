import 'package:flutter/foundation.dart';

import '../data/warung_catalog_repository.dart';

/// Provider manajemen state untuk fitur katalog warung (`lib/features/warung_catalog/`).
///
/// Menjembatani Screen dengan kontrak [WarungCatalogRepository] (mendukung
/// Dependency Injection untuk automated test memakai fake repository).
class WarungCatalogProvider extends ChangeNotifier {
  WarungCatalogProvider({WarungCatalogRepository? repository})
      : _repository = repository ?? SupabaseWarungCatalogRepository();

  static const int maxSearchQueryLength = 60;

  final WarungCatalogRepository _repository;

  List<WarungCatalogItem> _allApprovedWarungs = const <WarungCatalogItem>[];
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;

  String _searchQuery = '';
  String? _searchValidationError;

  int? _budgetMaxPerMeal;
  bool _isBudgetMatcherActive = false;

  /// Status proses pemuatan data dari Supabase.
  bool get isLoading => _isLoading;

  /// Bernilai `true` jika pemuatan pertama sudah pernah selesai dijalankan.
  bool get hasLoadedOnce => _hasLoadedOnce;

  /// Pesan error ramah pengguna apabila pengambilan data gagal.
  String? get errorMessage => _errorMessage;

  /// Kata kunci pencarian aktif yang sudah di-trim.
  String get searchQuery => _searchQuery;

  /// Pesan validasi input pencarian apabila tidak memenuhi aturan.
  String? get searchValidationError => _searchValidationError;

  /// Batas harga per porsi (Rp) dari Smart Budget Matcher (bila tersedia).
  int? get budgetMaxPerMeal => _budgetMaxPerMeal;

  /// Menandakan apakah chip pintas Smart Budget Matcher sedang aktif.
  bool get isBudgetMatcherActive => _isBudgetMatcherActive;

  /// Jumlah seluruh warung terverifikasi (`APPROVED`) sebelum disaring pencarian/budget.
  int get totalApprovedCount => _allApprovedWarungs.length;

  /// Menandakan apakah ada pencarian atau chip Smart Budget Matcher yang sedang aktif.
  bool get hasActiveQuickFilters =>
      _searchQuery.isNotEmpty || _isBudgetMatcherActive;

  /// Daftar warung `APPROVED` yang sudah tersaring oleh pencarian & Smart Budget Matcher.
  List<WarungCatalogItem> get warungs {
    final normalizedQuery = _searchQuery.toLowerCase();

    return _allApprovedWarungs.where((warung) {
      // Pastikan hanya warung APPROVED yang pernah ditampilkan di katalog publik.
      if (!warung.isApproved) {
        return false;
      }

      // Saring berdasarkan batas harga Smart Budget Matcher bila chip aktif.
      if (_isBudgetMatcherActive && _budgetMaxPerMeal != null) {
        if (warung.priceMin > _budgetMaxPerMeal!) {
          return false;
        }
      }

      // Saring berdasarkan kata kunci nama warung, patokan kos, atau nama menu.
      if (normalizedQuery.isNotEmpty) {
        final matchesName = warung.name.toLowerCase().contains(normalizedQuery);
        final matchesLandmark = warung.addressLandmark
            .toLowerCase()
            .contains(normalizedQuery);
        final matchesMenu = warung.menus.any(
          (menu) => menu.menuName.toLowerCase().contains(normalizedQuery),
        );

        if (!matchesName && !matchesLandmark && !matchesMenu) {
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

  /// Mereset pencarian dan chip Smart Budget Matcher sekaligus.
  void resetQuickFilters() {
    _searchQuery = '';
    _searchValidationError = null;
    _isBudgetMatcherActive = false;
    notifyListeners();
  }
}
