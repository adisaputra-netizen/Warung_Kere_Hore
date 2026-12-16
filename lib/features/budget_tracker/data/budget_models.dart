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

  final int totalExpense;
  final int mainMealCount;
  final int snackCount;

  int get totalTransactions => mainMealCount + snackCount;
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

  /// Memformat [DateTime] menjadi tampilan tanggal Bahasa Indonesia yang aman
  /// tanpa memerlukan `initializeDateFormatting`.
  static String formatDisplayDate(DateTime date) {
    final dayName = _indonesianDays[date.weekday - 1];
    final monthName = _indonesianMonths[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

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
