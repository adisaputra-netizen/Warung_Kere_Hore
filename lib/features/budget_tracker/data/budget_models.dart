import 'package:intl/intl.dart';

/// Konstanta kontrak Named Routes yang digunakan oleh modul `budget_tracker`
/// sesuai tabel kontrak pada `docs/ARCHITECTURE.md` bagian 3.2.
class BudgetRoutes {
  const BudgetRoutes._();

  static const String budgetCalculator = '/budget-calculator';
  static const String addExpense = '/add-expense';
  static const String budgetHistory = '/budget-history';
  static const String warungFilter = '/warung-filter';
  static const String warungHome = '/warung-home';
}

/// Model data anggaran makan harian (`daily_budgets`) yang tersimpan offline
/// di SQLite lokal dan terisolasi per `user_id` serta tanggal (`YYYY-MM-DD`).
class DailyBudget {
  const DailyBudget({
    this.id,
    required this.userId,
    required this.budgetDate,
    required this.totalBudget,
    required this.mealTarget,
    required this.maxPerMeal,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String userId;
  final String budgetDate;
  final int totalBudget;
  final int mealTarget;
  final int maxPerMeal;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory DailyBudget.fromMap(Map<String, Object?> map) {
    return DailyBudget(
      id: map['id'] as int?,
      userId: (map['user_id'] as String?) ?? '',
      budgetDate: (map['budget_date'] as String?) ?? '',
      totalBudget: (map['total_budget'] as int?) ?? 0,
      mealTarget: (map['meal_target'] as int?) ?? 1,
      maxPerMeal: (map['max_per_meal'] as int?) ?? 0,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'user_id': userId,
      'budget_date': budgetDate,
      'total_budget': totalBudget,
      'meal_target': mealTarget,
      'max_per_meal': maxPerMeal,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  DailyBudget copyWith({
    int? id,
    String? userId,
    String? budgetDate,
    int? totalBudget,
    int? mealTarget,
    int? maxPerMeal,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyBudget(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      budgetDate: budgetDate ?? this.budgetDate,
      totalBudget: totalBudget ?? this.totalBudget,
      mealTarget: mealTarget ?? this.mealTarget,
      maxPerMeal: maxPerMeal ?? this.maxPerMeal,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Model data transaksi pengeluaran makan harian (`daily_expenses`) yang
/// tersimpan offline di SQLite lokal dan terisolasi per `user_id`.
class DailyExpense {
  const DailyExpense({
    this.id,
    required this.userId,
    required this.budgetDate,
    required this.warungName,
    required this.menuName,
    required this.amount,
    required this.mealSession,
    this.note,
    required this.createdAt,
  });

  static const String snackSessionName = 'Jajan';

  final int? id;
  final String userId;
  final String budgetDate;
  final String warungName;
  final String menuName;
  final int amount;
  final String mealSession;
  final String? note;
  final DateTime createdAt;

  /// Bernilai `true` bila sesi adalah `Jajan` (hanya mengurangi sisa saldo,
  /// tidak mengurangi sisa target makan utama).
  bool get isSnackSession =>
      mealSession.trim().toLowerCase() == snackSessionName.toLowerCase();

  /// Bernilai `true` bila sesi adalah makan utama (`Sarapan`, `Makan Siang`,
  /// `Makan Malam`) yang mengurangi sisa saldo sekaligus sisa target makan.
  bool get isMainMealSession => !isSnackSession;

  factory DailyExpense.fromMap(Map<String, Object?> map) {
    final rawNote = (map['note'] as String?)?.trim();
    return DailyExpense(
      id: map['id'] as int?,
      userId: (map['user_id'] as String?) ?? '',
      budgetDate: (map['budget_date'] as String?) ?? '',
      warungName: (map['warung_name'] as String?) ?? '',
      menuName: (map['menu_name'] as String?) ?? '',
      amount: (map['amount'] as int?) ?? 0,
      mealSession: (map['meal_session'] as String?) ?? 'Makan Siang',
      note: (rawNote == null || rawNote.isEmpty) ? null : rawNote,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'user_id': userId,
      'budget_date': budgetDate,
      'warung_name': warungName,
      'menu_name': menuName,
      'amount': amount,
      'meal_session': mealSession,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  DailyExpense copyWith({
    int? id,
    String? userId,
    String? budgetDate,
    String? warungName,
    String? menuName,
    int? amount,
    String? mealSession,
    String? note,
    DateTime? createdAt,
  }) {
    return DailyExpense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      budgetDate: budgetDate ?? this.budgetDate,
      warungName: warungName ?? this.warungName,
      menuName: menuName ?? this.menuName,
      amount: amount ?? this.amount,
      mealSession: mealSession ?? this.mealSession,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Ringkasan pengeluaran makan harian pada satu tanggal untuk kebutuhan
/// kalkulasi dinamis Smart Budget Matcher:
/// - Sesi makan utama (`Sarapan`, `Makan Siang`, `Makan Malam`) mengurangi
///   sisa saldo dan sisa target makan.
/// - Sesi `Jajan` hanya mengurangi sisa saldo tanpa mengurangi target makan.
class TodayExpenseSummary {
  const TodayExpenseSummary({
    required this.totalExpense,
    required this.mainMealCount,
    required this.snackCount,
  });

  const TodayExpenseSummary.empty()
    : totalExpense = 0,
      mainMealCount = 0,
      snackCount = 0;

  factory TodayExpenseSummary.fromExpenses(List<DailyExpense> expenses) {
    var totalExpense = 0;
    var mainMealCount = 0;
    var snackCount = 0;

    for (final item in expenses) {
      totalExpense += item.amount;
      if (item.isSnackSession) {
        snackCount += 1;
      } else {
        mainMealCount += 1;
      }
    }

    return TodayExpenseSummary(
      totalExpense: totalExpense,
      mainMealCount: mainMealCount,
      snackCount: snackCount,
    );
  }

  final int totalExpense;
  final int mainMealCount;
  final int snackCount;

  int get totalTransactions => mainMealCount + snackCount;
}

/// Status rekap saldo harian berdasarkan perbandingan total anggaran dan
/// total pengeluaran pada satu tanggal.
enum DailyRecapStatus {
  hemat('Hemat'),
  pas('Pas'),
  overbudget('Overbudget'),
  belumDiatur('Tanpa Budget');

  const DailyRecapStatus(this.label);

  final String label;
}

/// Model gabungan rekap harian dari tabel `daily_budgets` dan `daily_expenses`
/// untuk satu tanggal (`YYYY-MM-DD`) milik `user_id` aktif.
class DailyBudgetRecap {
  const DailyBudgetRecap({
    required this.budgetDate,
    this.budget,
    required this.expenses,
  });

  final String budgetDate;
  final DailyBudget? budget;
  final List<DailyExpense> expenses;

  TodayExpenseSummary get expenseSummary =>
      TodayExpenseSummary.fromExpenses(expenses);

  int get totalExpense => expenseSummary.totalExpense;

  int get mainMealCount => expenseSummary.mainMealCount;

  int get snackCount => expenseSummary.snackCount;

  int? get totalBudget => budget?.totalBudget;

  int? get mealTarget => budget?.mealTarget;

  /// Sisa saldo harian (`totalBudget - totalExpense`), bernilai `null` bila
  /// anggaran belum diatur pada tanggal tersebut.
  int? get remainingBalance {
    final currentBudget = budget;
    if (currentBudget == null) {
      return null;
    }
    return currentBudget.totalBudget - totalExpense;
  }

  /// Sisa target makan utama pada tanggal tersebut (minimal `0`).
  int get remainingMealTarget {
    final currentBudget = budget;
    if (currentBudget == null) {
      return 0;
    }
    final remaining = currentBudget.mealTarget - mainMealCount;
    return remaining > 0 ? remaining : 0;
  }

  /// Batas harga per porsi pada tanggal tersebut sesuai rumus PRD.
  int? get maxPerMeal {
    final remaining = remainingBalance;
    if (remaining == null) {
      return null;
    }
    return BudgetFormatter.calculateMaxPerMeal(
      remainingBalance: remaining,
      remainingMealTarget: remainingMealTarget,
    );
  }

  /// Status rekap harian:
  /// - `'Hemat'` jika sisa saldo `> 0`
  /// - `'Pas'` jika sisa saldo `== 0`
  /// - `'Overbudget'` jika sisa saldo `< 0`
  /// - `'Tanpa Budget'` jika anggaran tanggal tersebut belum diatur
  DailyRecapStatus get status {
    final remaining = remainingBalance;
    if (remaining == null) {
      return DailyRecapStatus.belumDiatur;
    }
    if (remaining > 0) {
      return DailyRecapStatus.hemat;
    }
    if (remaining == 0) {
      return DailyRecapStatus.pas;
    }
    return DailyRecapStatus.overbudget;
  }

  String get statusLabel => status.label;
}

/// Utilitas kalkulasi dan pemformatan nominal Rupiah (`intl`) serta tanggal
/// pada modul `budget_tracker`.
class BudgetFormatter {
  const BudgetFormatter._();

  static final NumberFormat _rupiahNumberFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _timeFormat = DateFormat('HH:mm');

  static const List<String> _indonesianDays = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _indonesianMonths = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Memformat nominal integer menjadi format Rupiah menggunakan `intl`,
  /// contoh: `10000` -> `'Rp10.000'`, `-5000` -> `'-Rp5.000'`.
  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final formatted = _rupiahNumberFormat.format(amount.abs()).trim();
    return isNegative ? '-$formatted' : formatted;
  }

  /// Memformat [DateTime] menjadi kunci tanggal ISO `'YYYY-MM-DD'`.
  static String formatIsoDate(DateTime date) => _isoDateFormat.format(date);

  /// Mem-parse string tanggal ISO `'YYYY-MM-DD'` menjadi [DateTime],
  /// mengembalikan `null` jika format tidak valid.
  static DateTime? tryParseIsoDate(String? isoDate) {
    final trimmed = isoDate?.trim();
    if (trimmed == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
      return null;
    }
    return DateTime.tryParse(trimmed);
  }

  /// Memformat [DateTime] menjadi tampilan tanggal Bahasa Indonesia yang aman
  /// tanpa memerlukan `initializeDateFormatting`.
  static String formatDisplayDate(DateTime date) {
    final dayName = _indonesianDays[date.weekday - 1];
    final monthName = _indonesianMonths[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  /// Memformat string tanggal ISO `'YYYY-MM-DD'` ke tampilan Bahasa Indonesia.
  static String formatDisplayDateFromIso(String isoDate) {
    final parsed = tryParseIsoDate(isoDate);
    if (parsed == null) {
      return isoDate;
    }
    return formatDisplayDate(parsed);
  }

  /// Memformat waktu transaksi menjadi `'HH:mm'` (misal `'12:30'`).
  static String formatTime(DateTime dateTime) => _timeFormat.format(dateTime);

  /// Menghitung batas harga per porsi sesuai rumus PRD:
  /// `floor(max(sisaSaldo, 0) / max(sisaTargetMakan, 1))`.
  static int calculateMaxPerMeal({
    required int remainingBalance,
    required int remainingMealTarget,
  }) {
    final safeBalance = remainingBalance > 0 ? remainingBalance : 0;
    final safeMeals = remainingMealTarget > 1 ? remainingMealTarget : 1;
    return safeBalance ~/ safeMeals;
  }
}
