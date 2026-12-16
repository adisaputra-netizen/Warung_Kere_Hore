import 'package:flutter/foundation.dart';

import '../data/budget_repository.dart';

/// State management (`ChangeNotifier`) untuk fitur Smart Budget Matcher
/// (`lib/features/budget_tracker/`).
///
/// Menerima kontrak abstrak [BudgetRepository] lewat constructor agar mendukung
/// *fake repository* saat automated testing.
class BudgetProvider extends ChangeNotifier {
  BudgetProvider(
    this._repository, {
    String? initialUserId,
    DateTime Function()? clock,
  }) : _explicitUserId = _normalizeUserId(initialUserId),
       _clock = clock ?? DateTime.now;

  static const String defaultOfflineUserId = 'local_guest';

  final BudgetRepository _repository;
  final DateTime Function() _clock;

  String? _explicitUserId;
  String? _loadedUserId;
  String? _loadedDate;

  DailyBudget? _todayBudget;
  TodayExpenseSummary _todayExpenseSummary = const TodayExpenseSummary.empty();

  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasInitialized = false;
  String? _errorMessage;

  DailyBudget? get todayBudget => _todayBudget;

  TodayExpenseSummary get todayExpenseSummary => _todayExpenseSummary;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  bool get isBusy => _isLoading || _isSaving;

  bool get hasInitialized => _hasInitialized;

  bool get hasBudgetToday => _todayBudget != null;

  String? get errorMessage => _errorMessage;

  DateTime get today => _clock();

  String get todayDateKey => BudgetFormatter.formatIsoDate(_clock());

  /// Mengembalikan `user_id` efektif yang dipakai untuk mengisolasi data
  /// anggaran lokal per akun.
  String get effectiveUserId => _resolveUserId();

  /// Total pengeluaran makan hari ini (Rp).
  int get totalSpentToday => _todayExpenseSummary.totalExpense;

  /// Jumlah sesi makan utama hari ini (`Sarapan`, `Makan Siang`, `Makan Malam`).
  int get mainMealCountToday => _todayExpenseSummary.mainMealCount;

  /// Jumlah sesi `Jajan` hari ini (tidak mengurangi sisa target makan utama).
  int get snackCountToday => _todayExpenseSummary.snackCount;

  /// Sisa saldo makan harian (`total_budget - total_pengeluaran`), bernilai
  /// `null` apabila anggaran hari ini belum diatur.
  int? get remainingBalance {
    final budget = _todayBudget;
    if (budget == null) {
      return null;
    }
    return budget.totalBudget - _todayExpenseSummary.totalExpense;
  }

  /// Sisa target frekuensi makan utama hari ini (minimal `0`).
  int get remainingMealTarget {
    final budget = _todayBudget;
    if (budget == null) {
      return 0;
    }
    final remaining = budget.mealTarget - _todayExpenseSummary.mainMealCount;
    return remaining > 0 ? remaining : 0;
  }

  /// Bernilai `true` apabila pengeluaran hari ini melebihi saldo harian.
  bool get isOverbudget {
    final remaining = remainingBalance;
    return remaining != null && remaining < 0;
  }

  /// Batas harga per porsi aktif (`Rp`) yang diekspos agar dapat dibaca oleh
  /// modul katalog warung (`WarungCatalogProvider` / Screen 7 & Screen 8).
  ///
  /// Rumus wajib PRD: `floor(max(sisaSaldo, 0) / max(sisaTargetMakan, 1))`.
  /// Bernilai `null` apabila anggaran hari ini belum diatur.
  int? get activeMaxPerMeal {
    final remaining = remainingBalance;
    if (remaining == null) {
      return null;
    }
    return BudgetFormatter.calculateMaxPerMeal(
      remainingBalance: remaining,
      remainingMealTarget: remainingMealTarget,
    );
  }

  /// Memperbarui akun pengguna aktif (misalnya ketika terjadi login/logout atau
  /// perpindahan akun pada perangkat yang sama) dan segera membersihkan state
  /// akun sebelumnya.
  Future<void> setActiveUserId(String? userId, {bool reload = true}) async {
    final normalized = _normalizeUserId(userId);
    if (_explicitUserId == normalized && _loadedUserId == normalized) {
      return;
    }

    _explicitUserId = normalized;
    _resetStateForContextChange();
    notifyListeners();

    if (reload) {
      await loadTodayBudget(userId: normalized);
    }
  }

  /// Memuat anggaran harian dan ringkasan pengeluaran hari ini dari SQLite
  /// lokal untuk `user_id` aktif dan tanggal hari ini (`YYYY-MM-DD`).
  Future<void> loadTodayBudget({String? userId}) async {
    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    final dateKey = todayDateKey;

    if (_loadedUserId != resolvedUserId || _loadedDate != dateKey) {
      _resetStateForContextChange();
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final budget = await _repository.getDailyBudget(
        userId: resolvedUserId,
        budgetDate: dateKey,
      );
      final expenseSummary = await _repository.getTodayExpenseSummary(
        userId: resolvedUserId,
        budgetDate: dateKey,
      );

      _todayBudget = budget;
      _todayExpenseSummary = expenseSummary;
      _loadedUserId = resolvedUserId;
      _loadedDate = dateKey;
      _hasInitialized = true;
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage =
          'Terjadi kendala saat memuat anggaran harian dari penyimpanan lokal. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menyimpan atau memperbarui (*upsert*) anggaran harian hari ini ke SQLite
  /// lokal berdasarkan `(user_id, YYYY-MM-DD)`.
  ///
  /// Mengembalikan `true` jika penyimpanan berhasil, `false` jika gagal.
  Future<bool> saveDailyBudget({
    required int totalBudget,
    required int mealTarget,
    String? userId,
  }) async {
    if (totalBudget <= 0) {
      _errorMessage = 'Saldo makan harian wajib lebih besar dari Rp0.';
      notifyListeners();
      return false;
    }
    if (mealTarget < 1) {
      _errorMessage = 'Target frekuensi makan wajib minimal 1 kali sehari.';
      notifyListeners();
      return false;
    }

    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    final dateKey = todayDateKey;
    final initialMaxPerMeal = BudgetFormatter.calculateMaxPerMeal(
      remainingBalance: totalBudget,
      remainingMealTarget: mealTarget,
    );

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final savedBudget = await _repository.upsertDailyBudget(
        userId: resolvedUserId,
        budgetDate: dateKey,
        totalBudget: totalBudget,
        mealTarget: mealTarget,
        maxPerMeal: initialMaxPerMeal,
      );
      final expenseSummary = await _repository.getTodayExpenseSummary(
        userId: resolvedUserId,
        budgetDate: dateKey,
      );

      _todayBudget = savedBudget;
      _todayExpenseSummary = expenseSummary;
      _loadedUserId = resolvedUserId;
      _loadedDate = dateKey;
      _hasInitialized = true;
      return true;
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Gagal menyimpan anggaran harian ke penyimpanan lokal. Silakan coba lagi.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Menghapus pesan error aktif dari state UI.
  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  void _resetStateForContextChange() {
    _todayBudget = null;
    _todayExpenseSummary = const TodayExpenseSummary.empty();
    _errorMessage = null;
    _loadedUserId = null;
    _loadedDate = null;
  }

  String _resolveUserId({String? overrideUserId}) {
    final normalizedOverride = _normalizeUserId(overrideUserId);
    if (normalizedOverride != null) {
      return normalizedOverride;
    }

    if (_explicitUserId != null) {
      return _explicitUserId!;
    }

    final repositoryUserId = _normalizeUserId(_repository.getActiveUserId());
    if (repositoryUserId != null) {
      return repositoryUserId;
    }

    return defaultOfflineUserId;
  }

  static String? _normalizeUserId(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
