import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../data/budget_repository.dart';

/// State management (`ChangeNotifier`) untuk fitur Smart Budget Matcher &
/// Pencatat Pengeluaran Offline (`lib/features/budget_tracker/`).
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
  List<DailyExpense> _todayExpenses = <DailyExpense>[];
  TodayExpenseSummary _todayExpenseSummary = const TodayExpenseSummary.empty();

  String? _selectedExpenseDate;
  String? _loadedExpenseUserId;
  DailyBudget? _selectedDateBudget;
  List<DailyExpense> _selectedDateExpenses = <DailyExpense>[];

  List<DailyBudgetRecap> _historyRecaps = <DailyBudgetRecap>[];
  String? _historyStartDate;
  String? _historyEndDate;
  String? _loadedHistoryUserId;
  String? _historyValidationError;
  int? _deletingExpenseId;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isLoadingExpenses = false;
  bool _isSavingExpense = false;
  bool _isLoadingHistory = false;
  bool _hasInitialized = false;
  String? _errorMessage;

  DailyBudget? get todayBudget => _todayBudget;

  List<DailyExpense> get todayExpenses =>
      List<DailyExpense>.unmodifiable(_todayExpenses);

  TodayExpenseSummary get todayExpenseSummary => _todayExpenseSummary;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  bool get isLoadingExpenses => _isLoadingExpenses;

  bool get isSavingExpense => _isSavingExpense;

  bool get isLoadingHistory => _isLoadingHistory;

  int? get deletingExpenseId => _deletingExpenseId;

  bool get isDeletingExpense => _deletingExpenseId != null;

  bool get isBusy =>
      _isLoading ||
      _isSaving ||
      _isLoadingExpenses ||
      _isSavingExpense ||
      _isLoadingHistory ||
      isDeletingExpense;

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

  // ---------------------------------------------------------------------------
  // State untuk Screen 5 (Catat Pengeluaran) — mendukung argumen `budgetDate`
  // ---------------------------------------------------------------------------

  /// Tanggal aktif (`YYYY-MM-DD`) yang sedang dibuka pada Screen 5.
  String get activeExpenseDate => _selectedExpenseDate ?? todayDateKey;

  /// Anggaran harian pada [activeExpenseDate] (bisa `null` jika belum diatur).
  DailyBudget? get activeExpenseBudget =>
      activeExpenseDate == todayDateKey ? _todayBudget : _selectedDateBudget;

  /// Daftar pengeluaran tercatat pada [activeExpenseDate].
  List<DailyExpense> get activeDateExpenses => List<DailyExpense>.unmodifiable(
    activeExpenseDate == todayDateKey ? _todayExpenses : _selectedDateExpenses,
  );

  /// Ringkasan pengeluaran pada [activeExpenseDate] (membedakan sesi makan
  /// utama vs `Jajan`).
  TodayExpenseSummary get activeExpenseSummary =>
      TodayExpenseSummary.fromExpenses(activeDateExpenses);

  int get activeDateTotalSpent => activeExpenseSummary.totalExpense;

  int get activeDateMainMealCount => activeExpenseSummary.mainMealCount;

  int get activeDateSnackCount => activeExpenseSummary.snackCount;

  /// Sisa saldo pada [activeExpenseDate], bernilai `null` bila budget belum diatur.
  int? get activeDateRemainingBalance {
    final budget = activeExpenseBudget;
    if (budget == null) {
      return null;
    }
    return budget.totalBudget - activeDateTotalSpent;
  }

  /// Sisa target makan utama pada [activeExpenseDate] (minimal `0`).
  int get activeDateRemainingMealTarget {
    final budget = activeExpenseBudget;
    if (budget == null) {
      return 0;
    }
    final remaining = budget.mealTarget - activeDateMainMealCount;
    return remaining > 0 ? remaining : 0;
  }

  /// Bernilai `true` apabila pengeluaran pada [activeExpenseDate] melampaui
  /// saldo harian (`Sisa Saldo < 0`).
  bool get isActiveDateOverbudget {
    final remaining = activeDateRemainingBalance;
    return remaining != null && remaining < 0;
  }

  /// Batas harga per porsi berikutnya pada [activeExpenseDate] sesuai rumus:
  /// `floor(max(sisaSaldo, 0) / max(sisaTargetMakan, 1))`.
  /// Bernilai `0` saat *overbudget*, dan `null` bila anggaran belum diatur.
  int? get activeDateMaxPerMeal {
    final remaining = activeDateRemainingBalance;
    if (remaining == null) {
      return null;
    }
    return BudgetFormatter.calculateMaxPerMeal(
      remainingBalance: remaining,
      remainingMealTarget: activeDateRemainingMealTarget,
    );
  }

  // ---------------------------------------------------------------------------
  // State untuk Screen 6 (Riwayat & Rekap Saldo Harian)
  // ---------------------------------------------------------------------------

  /// Daftar rekap harian gabungan (`daily_budgets` & `daily_expenses`) milik
  /// `user_id` aktif yang sesuai dengan filter rentang tanggal.
  List<DailyBudgetRecap> get historyRecaps =>
      List<DailyBudgetRecap>.unmodifiable(_historyRecaps);

  String? get historyStartDate => _historyStartDate;

  String? get historyEndDate => _historyEndDate;

  String? get historyValidationError => _historyValidationError;

  bool get hasActiveHistoryFilter =>
      _historyStartDate != null || _historyEndDate != null;

  int get historyTotalBudget => _historyRecaps.fold<int>(
    0,
    (int total, DailyBudgetRecap recap) => total + (recap.totalBudget ?? 0),
  );

  int get historyTotalSpent => _historyRecaps.fold<int>(
    0,
    (int total, DailyBudgetRecap recap) => total + recap.totalExpense,
  );

  int get historyOverbudgetDays => _historyRecaps
      .where(
        (DailyBudgetRecap recap) => recap.status == DailyRecapStatus.overbudget,
      )
      .length;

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

  /// Memuat anggaran harian dan daftar pengeluaran hari ini dari SQLite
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
      final expenses = await _repository.getExpensesByDate(
        userId: resolvedUserId,
        budgetDate: dateKey,
      );

      _todayBudget = budget;
      _todayExpenses = expenses;
      _todayExpenseSummary = TodayExpenseSummary.fromExpenses(expenses);
      _loadedUserId = resolvedUserId;
      _loadedDate = dateKey;
      _hasInitialized = true;

      if (_selectedExpenseDate == null || _selectedExpenseDate == dateKey) {
        _selectedExpenseDate = dateKey;
        _selectedDateBudget = budget;
        _selectedDateExpenses = expenses;
        _loadedExpenseUserId = resolvedUserId;
      }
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
      final expenses = await _repository.getExpensesByDate(
        userId: resolvedUserId,
        budgetDate: dateKey,
      );

      _todayBudget = savedBudget;
      _todayExpenses = expenses;
      _todayExpenseSummary = TodayExpenseSummary.fromExpenses(expenses);
      _loadedUserId = resolvedUserId;
      _loadedDate = dateKey;
      _hasInitialized = true;

      if (_selectedExpenseDate == dateKey) {
        _selectedDateBudget = savedBudget;
        _selectedDateExpenses = expenses;
        _loadedExpenseUserId = resolvedUserId;
      }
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

  /// Memuat anggaran dan daftar pengeluaran makan pada tanggal tertentu
  /// (`budgetDate`, default hari ini) untuk `user_id` aktif.
  Future<void> loadExpensesForDate({
    String? budgetDate,
    String? userId,
  }) async {
    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    final targetDate = _normalizeDateKey(budgetDate) ?? todayDateKey;

    if (_loadedExpenseUserId != resolvedUserId ||
        _selectedExpenseDate != targetDate) {
      _selectedExpenseDate = targetDate;
      _selectedDateBudget = null;
      _selectedDateExpenses = <DailyExpense>[];
    }

    _isLoadingExpenses = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final budget = await _repository.getDailyBudget(
        userId: resolvedUserId,
        budgetDate: targetDate,
      );
      final expenses = await _repository.getExpensesByDate(
        userId: resolvedUserId,
        budgetDate: targetDate,
      );

      _selectedExpenseDate = targetDate;
      _selectedDateBudget = budget;
      _selectedDateExpenses = expenses;
      _loadedExpenseUserId = resolvedUserId;

      if (targetDate == todayDateKey) {
        _todayBudget = budget;
        _todayExpenses = expenses;
        _todayExpenseSummary = TodayExpenseSummary.fromExpenses(expenses);
        _loadedUserId = resolvedUserId;
        _loadedDate = targetDate;
        _hasInitialized = true;
      }
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage =
          'Terjadi kendala saat memuat catatan pengeluaran dari penyimpanan lokal. Silakan coba lagi.';
    } finally {
      _isLoadingExpenses = false;
      notifyListeners();
    }
  }

  /// Mencatat pengeluaran makan harian ke SQLite `daily_expenses` untuk
  /// `user_id` aktif dan `budgetDate` terkait, lalu menghitung ulang sisa
  /// saldo, sisa target makan, dan batas porsi berikutnya.
  ///
  /// Pencatatan tetap diizinkan meskipun `daily_budgets` belum diatur maupun
  /// ketika transaksi mengakibatkan kondisi *overbudget* (`Sisa Saldo < 0`).
  Future<bool> addExpense({
    required String warungName,
    required String menuName,
    required int amount,
    required String mealSession,
    String? note,
    String? budgetDate,
    String? userId,
  }) async {
    final cleanWarung = warungName.trim();
    final cleanMenu = menuName.trim();
    final cleanSession = mealSession.trim();

    if (cleanWarung.isEmpty) {
      _errorMessage = 'Nama warung wajib diisi.';
      notifyListeners();
      return false;
    }
    if (cleanMenu.isEmpty) {
      _errorMessage = 'Nama menu wajib diisi.';
      notifyListeners();
      return false;
    }
    if (amount <= 0) {
      _errorMessage = 'Nominal pengeluaran wajib lebih besar dari Rp0.';
      notifyListeners();
      return false;
    }
    if (!AppConstants.mealSessions.contains(cleanSession)) {
      _errorMessage =
          'Pilihan sesi makan tidak valid. Pilih Sarapan, Makan Siang, Makan Malam, atau Jajan.';
      notifyListeners();
      return false;
    }

    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    final targetDate = _normalizeDateKey(budgetDate) ?? activeExpenseDate;

    _isSavingExpense = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.addExpense(
        userId: resolvedUserId,
        budgetDate: targetDate,
        warungName: cleanWarung,
        menuName: cleanMenu,
        amount: amount,
        mealSession: cleanSession,
        note: note?.trim(),
      );

      final budget = await _repository.getDailyBudget(
        userId: resolvedUserId,
        budgetDate: targetDate,
      );
      final expenses = await _repository.getExpensesByDate(
        userId: resolvedUserId,
        budgetDate: targetDate,
      );

      _selectedExpenseDate = targetDate;
      _selectedDateBudget = budget;
      _selectedDateExpenses = expenses;
      _loadedExpenseUserId = resolvedUserId;

      if (targetDate == todayDateKey) {
        _todayBudget = budget;
        _todayExpenses = expenses;
        _todayExpenseSummary = TodayExpenseSummary.fromExpenses(expenses);
        _loadedUserId = resolvedUserId;
        _loadedDate = targetDate;
        _hasInitialized = true;
      }

      return true;
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Gagal menyimpan pengeluaran makan ke penyimpanan lokal. Silakan coba lagi.';
      return false;
    } finally {
      _isSavingExpense = false;
      notifyListeners();
    }
  }

  /// Menghapus transaksi pengeluaran milik `user_id` aktif di SQLite lalu
  /// menyinkronkan ulang ringkasan saldo dan batas porsi.
  Future<bool> deleteExpense({
    required int expenseId,
    String? budgetDate,
    String? userId,
  }) async {
    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    final targetDate = _normalizeDateKey(budgetDate) ?? activeExpenseDate;

    _isSavingExpense = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteExpense(
        userId: resolvedUserId,
        expenseId: expenseId,
      );

      final budget = await _repository.getDailyBudget(
        userId: resolvedUserId,
        budgetDate: targetDate,
      );
      final expenses = await _repository.getExpensesByDate(
        userId: resolvedUserId,
        budgetDate: targetDate,
      );

      _selectedExpenseDate = targetDate;
      _selectedDateBudget = budget;
      _selectedDateExpenses = expenses;
      _loadedExpenseUserId = resolvedUserId;

      if (targetDate == todayDateKey) {
        _todayBudget = budget;
        _todayExpenses = expenses;
        _todayExpenseSummary = TodayExpenseSummary.fromExpenses(expenses);
        _loadedUserId = resolvedUserId;
        _loadedDate = targetDate;
        _hasInitialized = true;
      }
      return true;
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Gagal menghapus catatan pengeluaran dari penyimpanan lokal. Silakan coba lagi.';
      return false;
    } finally {
      _isSavingExpense = false;
      notifyListeners();
    }
  }

  /// Memvalidasi rentang tanggal (`startDate <= endDate`).
  /// Mengembalikan pesan error dalam Bahasa Indonesia jika tidak valid, atau
  /// `null` bila rentang tanggal valid.
  String? validateDateRange({String? startDate, String? endDate}) {
    final rawStart = startDate?.trim();
    final rawEnd = endDate?.trim();

    DateTime? parsedStart;
    if (rawStart != null && rawStart.isNotEmpty) {
      parsedStart = BudgetFormatter.tryParseIsoDate(rawStart);
      if (parsedStart == null) {
        return 'Format Tanggal Mulai tidak valid (gunakan YYYY-MM-DD).';
      }
    }

    DateTime? parsedEnd;
    if (rawEnd != null && rawEnd.isNotEmpty) {
      parsedEnd = BudgetFormatter.tryParseIsoDate(rawEnd);
      if (parsedEnd == null) {
        return 'Format Tanggal Akhir tidak valid (gunakan YYYY-MM-DD).';
      }
    }

    if (parsedStart != null &&
        parsedEnd != null &&
        parsedStart.isAfter(parsedEnd)) {
      return 'Tanggal mulai tidak boleh lebih besar dari tanggal akhir.';
    }

    return null;
  }

  /// Memuat riwayat gabungan harian (`daily_budgets` & `daily_expenses`) milik
  /// `user_id` aktif dari SQLite lokal sesuai rentang tanggal filter.
  ///
  /// Mengembalikan `false` jika validasi rentang tanggal gagal atau terjadi
  /// kesalahan pembacaan SQLite.
  Future<bool> loadBudgetHistory({
    String? startDate,
    String? endDate,
    bool useCurrentFilter = false,
    String? userId,
  }) async {
    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    final effectiveStart = useCurrentFilter ? _historyStartDate : startDate;
    final effectiveEnd = useCurrentFilter ? _historyEndDate : endDate;

    final validationError = validateDateRange(
      startDate: effectiveStart,
      endDate: effectiveEnd,
    );
    if (validationError != null) {
      _historyValidationError = validationError;
      notifyListeners();
      return false;
    }

    final normalizedStart = _normalizeDateKey(effectiveStart);
    final normalizedEnd = _normalizeDateKey(effectiveEnd);

    if (_loadedHistoryUserId != resolvedUserId) {
      _historyRecaps = <DailyBudgetRecap>[];
    }

    _historyStartDate = normalizedStart;
    _historyEndDate = normalizedEnd;
    _historyValidationError = null;
    _isLoadingHistory = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final recaps = await _repository.getBudgetHistory(
        userId: resolvedUserId,
        startDate: normalizedStart,
        endDate: normalizedEnd,
      );
      _historyRecaps = recaps;
      _loadedHistoryUserId = resolvedUserId;
      return true;
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Terjadi kendala saat memuat riwayat saldo harian dari penyimpanan lokal. Silakan coba lagi.';
      return false;
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  /// Menghapus filter rentang tanggal pada riwayat lalu memuat seluruh rekap
  /// harian milik `user_id` aktif.
  Future<void> resetHistoryFilter({String? userId}) async {
    _historyStartDate = null;
    _historyEndDate = null;
    _historyValidationError = null;
    await loadBudgetHistory(
      startDate: null,
      endDate: null,
      userId: userId,
    );
  }

  /// Menghapus transaksi pengeluaran dari halaman Riwayat (Screen 6) berdasarkan
  /// `id` dan `user_id` aktif, lalu otomatis memperbarui total pengeluaran,
  /// sisa saldo, status rekap tanggal tersebut, serta saldo hari ini.
  Future<bool> deleteHistoryExpense({
    required DailyExpense expense,
    String? userId,
  }) async {
    final expenseId = expense.id;
    if (expenseId == null) {
      _errorMessage =
          'Transaksi tidak memiliki ID yang valid sehingga tidak dapat dihapus.';
      notifyListeners();
      return false;
    }

    final resolvedUserId = _resolveUserId(overrideUserId: userId);
    _deletingExpenseId = expenseId;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteExpense(
        userId: resolvedUserId,
        expenseId: expenseId,
      );

      final updatedHistory = await _repository.getBudgetHistory(
        userId: resolvedUserId,
        startDate: _historyStartDate,
        endDate: _historyEndDate,
      );
      _historyRecaps = updatedHistory;
      _loadedHistoryUserId = resolvedUserId;

      if (expense.budgetDate == todayDateKey) {
        final todayBudget = await _repository.getDailyBudget(
          userId: resolvedUserId,
          budgetDate: todayDateKey,
        );
        final todayExpenses = await _repository.getExpensesByDate(
          userId: resolvedUserId,
          budgetDate: todayDateKey,
        );
        _todayBudget = todayBudget;
        _todayExpenses = todayExpenses;
        _todayExpenseSummary = TodayExpenseSummary.fromExpenses(todayExpenses);
        _loadedUserId = resolvedUserId;
        _loadedDate = todayDateKey;
      }

      if (_selectedExpenseDate == expense.budgetDate) {
        final dateBudget = await _repository.getDailyBudget(
          userId: resolvedUserId,
          budgetDate: expense.budgetDate,
        );
        final dateExpenses = await _repository.getExpensesByDate(
          userId: resolvedUserId,
          budgetDate: expense.budgetDate,
        );
        _selectedDateBudget = dateBudget;
        _selectedDateExpenses = dateExpenses;
        _loadedExpenseUserId = resolvedUserId;
      }

      return true;
    } on BudgetStorageException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Gagal menghapus transaksi dari riwayat lokal. Silakan coba lagi.';
      return false;
    } finally {
      _deletingExpenseId = null;
      notifyListeners();
    }
  }

  /// Menghapus pesan validasi filter tanggal pada halaman Riwayat.
  void clearHistoryValidationError() {
    if (_historyValidationError == null) {
      return;
    }
    _historyValidationError = null;
    notifyListeners();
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
    _todayExpenses = <DailyExpense>[];
    _todayExpenseSummary = const TodayExpenseSummary.empty();
    _selectedExpenseDate = null;
    _selectedDateBudget = null;
    _selectedDateExpenses = <DailyExpense>[];
    _loadedExpenseUserId = null;
    _historyRecaps = <DailyBudgetRecap>[];
    _loadedHistoryUserId = null;
    _historyValidationError = null;
    _deletingExpenseId = null;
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

  static String? _normalizeDateKey(String? dateKey) {
    final parsed = BudgetFormatter.tryParseIsoDate(dateKey);
    if (parsed == null) {
      return null;
    }
    return BudgetFormatter.formatIsoDate(parsed);
  }
}
