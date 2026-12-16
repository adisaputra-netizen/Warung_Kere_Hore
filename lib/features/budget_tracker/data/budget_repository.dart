import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/sqlite_helper.dart';
import 'budget_models.dart';

export 'budget_models.dart';

/// Exception khusus operasi penyimpanan lokal `budget_tracker` agar pesan
/// kesalahan tetap bersih dan ramah pengguna dalam Bahasa Indonesia.
class BudgetStorageException implements Exception {
  const BudgetStorageException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// Kontrak abstrak lapisan Repository untuk modul `budget_tracker`.
///
/// Dirancang sebagai `abstract interface class` agar `BudgetProvider` dapat
/// diuji secara terisolasi menggunakan *fake repository* tanpa SQLite asli.
abstract interface class BudgetRepository {
  /// Mengembalikan `user_id` akun yang sedang aktif jika tersedia.
  String? getActiveUserId();

  /// Membaca catatan anggaran harian berdasarkan `(user_id, budget_date)`.
  Future<DailyBudget?> getDailyBudget({
    required String userId,
    required String budgetDate,
  });

  /// Menyimpan atau memperbarui (*upsert*) anggaran harian berdasarkan
  /// kombinasi unik `(user_id, budget_date)`.
  Future<DailyBudget> upsertDailyBudget({
    required String userId,
    required String budgetDate,
    required int totalBudget,
    required int mealTarget,
    required int maxPerMeal,
  });

  /// Mengambil ringkasan pengeluaran harian untuk tanggal & `user_id` aktif
  /// agar batas porsi Smart Budget Matcher selalu terhitung secara dinamis.
  Future<TodayExpenseSummary> getTodayExpenseSummary({
    required String userId,
    required String budgetDate,
  });
}

/// Implementasi lokal [BudgetRepository] yang mengakses SQLite melalui
/// [SqliteHelper] agar berjalan 100% offline dan terisolasi per `user_id`.
class LocalBudgetRepository implements BudgetRepository {
  LocalBudgetRepository({
    SqliteHelper? sqliteHelper,
    this.activeUserIdResolver,
  }) : _sqliteHelper = sqliteHelper ?? SqliteHelper.instance;

  static const String _legacyUserId = 'legacy_local_user';
  static const String _snackSession = 'Jajan';

  final SqliteHelper _sqliteHelper;
  final String? Function()? activeUserIdResolver;

  Database? _verifiedSchemaDb;
  bool _expensesHasUserId = false;

  @override
  String? getActiveUserId() {
    final resolver = activeUserIdResolver;
    if (resolver != null) {
      final resolved = resolver().trimOrNull();
      if (resolved != null) {
        return resolved;
      }
    }

    try {
      final supabaseUserId = Supabase.instance.client.auth.currentUser?.id;
      return supabaseUserId.trimOrNull();
    } catch (_) {
      // Aman saat mode offline/test atau bila Supabase belum terinisialisasi.
      return null;
    }
  }

  @override
  Future<DailyBudget?> getDailyBudget({
    required String userId,
    required String budgetDate,
  }) async {
    try {
      final db = await _getPreparedDatabase();
      final rows = await db.query(
        SqliteHelper.tableDailyBudgets,
        where: 'user_id = ? AND budget_date = ?',
        whereArgs: <Object>[userId, budgetDate],
        limit: 1,
      );

      if (rows.isEmpty) {
        return null;
      }
      return DailyBudget.fromMap(rows.first);
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal memuat anggaran harian dari penyimpanan lokal.',
        error,
      );
    }
  }

  @override
  Future<DailyBudget> upsertDailyBudget({
    required String userId,
    required String budgetDate,
    required int totalBudget,
    required int mealTarget,
    required int maxPerMeal,
  }) async {
    try {
      final db = await _getPreparedDatabase();
      final now = DateTime.now();
      final nowIso = now.toIso8601String();

      return await db.transaction<DailyBudget>((Transaction txn) async {
        final existing = await txn.query(
          SqliteHelper.tableDailyBudgets,
          where: 'user_id = ? AND budget_date = ?',
          whereArgs: <Object>[userId, budgetDate],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          final current = DailyBudget.fromMap(existing.first);
          await txn.update(
            SqliteHelper.tableDailyBudgets,
            <String, Object?>{
              'total_budget': totalBudget,
              'meal_target': mealTarget,
              'max_per_meal': maxPerMeal,
              'updated_at': nowIso,
            },
            where: 'id = ?',
            whereArgs: <Object>[current.id!],
          );

          return current.copyWith(
            totalBudget: totalBudget,
            mealTarget: mealTarget,
            maxPerMeal: maxPerMeal,
            updatedAt: now,
          );
        }

        final insertedId = await txn.insert(
          SqliteHelper.tableDailyBudgets,
          <String, Object?>{
            'user_id': userId,
            'budget_date': budgetDate,
            'total_budget': totalBudget,
            'meal_target': mealTarget,
            'max_per_meal': maxPerMeal,
            'created_at': nowIso,
            'updated_at': nowIso,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        return DailyBudget(
          id: insertedId,
          userId: userId,
          budgetDate: budgetDate,
          totalBudget: totalBudget,
          mealTarget: mealTarget,
          maxPerMeal: maxPerMeal,
          createdAt: now,
          updatedAt: now,
        );
      });
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal menyimpan anggaran harian ke penyimpanan lokal.',
        error,
      );
    }
  }

  @override
  Future<TodayExpenseSummary> getTodayExpenseSummary({
    required String userId,
    required String budgetDate,
  }) async {
    try {
      final db = await _getPreparedDatabase();

      // Jika tabel `daily_expenses` belum memiliki kolom `user_id` (skema v1),
      // kembalikan ringkasan kosong agar isolasi data antar akun tetap terjaga.
      if (!_expensesHasUserId) {
        return const TodayExpenseSummary.empty();
      }

      final rows = await db.query(
        SqliteHelper.tableDailyExpenses,
        columns: <String>['amount', 'meal_session'],
        where: 'user_id = ? AND budget_date = ?',
        whereArgs: <Object>[userId, budgetDate],
      );

      var totalExpense = 0;
      var mainMealCount = 0;
      var snackCount = 0;

      for (final row in rows) {
        final amount = (row['amount'] as int?) ?? 0;
        final session = ((row['meal_session'] as String?) ?? '').trim();
        totalExpense += amount;

        if (session.toLowerCase() == _snackSession.toLowerCase()) {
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
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal membaca ringkasan pengeluaran hari ini dari penyimpanan lokal.',
        error,
      );
    }
  }

  /// Memastikan tabel `daily_budgets` mendukung isolasi multi-akun
  /// `UNIQUE(user_id, budget_date)` sesuai `docs/ARCHITECTURE.md` bagian 5.1,
  /// termasuk kompatibilitas mundur apabila `SqliteHelper` masih versi 1.
  Future<Database> _getPreparedDatabase() async {
    final db = await _sqliteHelper.database;
    if (identical(_verifiedSchemaDb, db) && db.isOpen) {
      return db;
    }

    await _ensureMultiUserBudgetSchema(db);
    _verifiedSchemaDb = db;
    return db;
  }

  Future<void> _ensureMultiUserBudgetSchema(Database db) async {
    final budgetColumns = await db.rawQuery(
      'PRAGMA table_info(${SqliteHelper.tableDailyBudgets})',
    );
    final hasBudgetUserId = budgetColumns.any(
      (Map<String, Object?> col) => col['name'] == 'user_id',
    );

    if (!hasBudgetUserId) {
      await db.transaction((Transaction txn) async {
        await txn.execute('''
          CREATE TABLE ${SqliteHelper.tableDailyBudgets}_v2 (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            budget_date TEXT NOT NULL,
            total_budget INTEGER NOT NULL,
            meal_target INTEGER NOT NULL,
            max_per_meal INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            UNIQUE(user_id, budget_date)
          )
        ''');

        await txn.execute(
          '''
          INSERT INTO ${SqliteHelper.tableDailyBudgets}_v2 (
            id,
            user_id,
            budget_date,
            total_budget,
            meal_target,
            max_per_meal,
            created_at,
            updated_at
          )
          SELECT
            id,
            ?,
            budget_date,
            total_budget,
            meal_target,
            max_per_meal,
            created_at,
            updated_at
          FROM ${SqliteHelper.tableDailyBudgets}
          ''',
          <Object>[_legacyUserId],
        );

        await txn.execute('DROP TABLE ${SqliteHelper.tableDailyBudgets}');
        await txn.execute(
          'ALTER TABLE ${SqliteHelper.tableDailyBudgets}_v2 '
          'RENAME TO ${SqliteHelper.tableDailyBudgets}',
        );
      });
    }

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_daily_budgets_user_date
      ON ${SqliteHelper.tableDailyBudgets} (user_id, budget_date)
    ''');

    final expenseColumns = await db.rawQuery(
      'PRAGMA table_info(${SqliteHelper.tableDailyExpenses})',
    );
    _expensesHasUserId = expenseColumns.any(
      (Map<String, Object?> col) => col['name'] == 'user_id',
    );
  }
}

extension on String? {
  String? trimOrNull() {
    final value = this?.trim();
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }
}
