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

  /// Mengambil daftar pengeluaran makan pada satu tanggal (`YYYY-MM-DD`)
  /// milik `user_id` aktif (diurutkan terbaru di atas).
  Future<List<DailyExpense>> getExpensesByDate({
    required String userId,
    required String budgetDate,
  });

  /// Menambahkan transaksi pengeluaran makan harian ke SQLite `daily_expenses`.
  Future<DailyExpense> addExpense({
    required String userId,
    required String budgetDate,
    required String warungName,
    required String menuName,
    required int amount,
    required String mealSession,
    String? note,
  });

  /// Memperbarui transaksi pengeluaran milik `user_id` aktif di SQLite.
  Future<DailyExpense> updateExpense(DailyExpense expense);

  /// Menghapus transaksi pengeluaran berdasarkan `id` milik `user_id` aktif.
  Future<void> deleteExpense({
    required String userId,
    required int expenseId,
  });

  /// Mengambil ringkasan pengeluaran harian untuk tanggal & `user_id` aktif
  /// agar batas porsi Smart Budget Matcher selalu terhitung secara dinamis.
  Future<TodayExpenseSummary> getTodayExpenseSummary({
    required String userId,
    required String budgetDate,
  });

  /// Mengambil daftar riwayat gabungan harian (`daily_budgets` + `daily_expenses`)
  /// milik `user_id` aktif, dengan filter rentang tanggal opsional (`YYYY-MM-DD`).
  Future<List<DailyBudgetRecap>> getBudgetHistory({
    required String userId,
    String? startDate,
    String? endDate,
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

  final SqliteHelper _sqliteHelper;
  final String? Function()? activeUserIdResolver;

  Database? _verifiedSchemaDb;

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
  Future<List<DailyExpense>> getExpensesByDate({
    required String userId,
    required String budgetDate,
  }) async {
    try {
      final db = await _getPreparedDatabase();
      final rows = await db.query(
        SqliteHelper.tableDailyExpenses,
        where: 'user_id = ? AND budget_date = ?',
        whereArgs: <Object>[userId, budgetDate],
        orderBy: 'created_at DESC, id DESC',
      );

      return rows
          .map((Map<String, Object?> row) => DailyExpense.fromMap(row))
          .toList(growable: false);
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal memuat daftar pengeluaran makan dari penyimpanan lokal.',
        error,
      );
    }
  }

  @override
  Future<DailyExpense> addExpense({
    required String userId,
    required String budgetDate,
    required String warungName,
    required String menuName,
    required int amount,
    required String mealSession,
    String? note,
  }) async {
    try {
      final db = await _getPreparedDatabase();
      final now = DateTime.now();
      final cleanNote = note.trimOrNull();

      final insertedId = await db.insert(
        SqliteHelper.tableDailyExpenses,
        <String, Object?>{
          'user_id': userId,
          'budget_date': budgetDate,
          'warung_name': warungName.trim(),
          'menu_name': menuName.trim(),
          'amount': amount,
          'meal_session': mealSession.trim(),
          'note': cleanNote,
          'created_at': now.toIso8601String(),
        },
      );

      return DailyExpense(
        id: insertedId,
        userId: userId,
        budgetDate: budgetDate,
        warungName: warungName.trim(),
        menuName: menuName.trim(),
        amount: amount,
        mealSession: mealSession.trim(),
        note: cleanNote,
        createdAt: now,
      );
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal menyimpan catatan pengeluaran makan ke penyimpanan lokal.',
        error,
      );
    }
  }

  @override
  Future<DailyExpense> updateExpense(DailyExpense expense) async {
    final expenseId = expense.id;
    if (expenseId == null) {
      throw const BudgetStorageException(
        'ID transaksi tidak valid sehingga pengeluaran tidak dapat diperbarui.',
      );
    }

    try {
      final db = await _getPreparedDatabase();
      final cleanNote = expense.note.trimOrNull();
      final updatedRows = await db.update(
        SqliteHelper.tableDailyExpenses,
        <String, Object?>{
          'budget_date': expense.budgetDate,
          'warung_name': expense.warungName.trim(),
          'menu_name': expense.menuName.trim(),
          'amount': expense.amount,
          'meal_session': expense.mealSession.trim(),
          'note': cleanNote,
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: <Object>[expenseId, expense.userId],
      );

      if (updatedRows == 0) {
        throw const BudgetStorageException(
          'Data pengeluaran tidak ditemukan untuk akun aktif.',
        );
      }

      return expense.copyWith(
        warungName: expense.warungName.trim(),
        menuName: expense.menuName.trim(),
        mealSession: expense.mealSession.trim(),
        note: cleanNote,
      );
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal memperbarui catatan pengeluaran di penyimpanan lokal.',
        error,
      );
    }
  }

  @override
  Future<void> deleteExpense({
    required String userId,
    required int expenseId,
  }) async {
    try {
      final db = await _getPreparedDatabase();
      await db.delete(
        SqliteHelper.tableDailyExpenses,
        where: 'id = ? AND user_id = ?',
        whereArgs: <Object>[expenseId, userId],
      );
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal menghapus catatan pengeluaran dari penyimpanan lokal.',
        error,
      );
    }
  }

  @override
  Future<TodayExpenseSummary> getTodayExpenseSummary({
    required String userId,
    required String budgetDate,
  }) async {
    final expenses = await getExpensesByDate(
      userId: userId,
      budgetDate: budgetDate,
    );
    return TodayExpenseSummary.fromExpenses(expenses);
  }

  @override
  Future<List<DailyBudgetRecap>> getBudgetHistory({
    required String userId,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final db = await _getPreparedDatabase();

      final whereClauses = <String>['user_id = ?'];
      final whereArgs = <Object>[userId];

      final cleanStart = startDate.trimOrNull();
      final cleanEnd = endDate.trimOrNull();

      if (cleanStart != null) {
        whereClauses.add('budget_date >= ?');
        whereArgs.add(cleanStart);
      }
      if (cleanEnd != null) {
        whereClauses.add('budget_date <= ?');
        whereArgs.add(cleanEnd);
      }

      final whereSql = whereClauses.join(' AND ');

      final budgetRows = await db.query(
        SqliteHelper.tableDailyBudgets,
        where: whereSql,
        whereArgs: whereArgs,
        orderBy: 'budget_date DESC',
      );
      final expenseRows = await db.query(
        SqliteHelper.tableDailyExpenses,
        where: whereSql,
        whereArgs: whereArgs,
        orderBy: 'budget_date DESC, created_at DESC, id DESC',
      );

      final budgetsByDate = <String, DailyBudget>{};
      for (final row in budgetRows) {
        final budget = DailyBudget.fromMap(row);
        budgetsByDate[budget.budgetDate] = budget;
      }

      final expensesByDate = <String, List<DailyExpense>>{};
      for (final row in expenseRows) {
        final expense = DailyExpense.fromMap(row);
        expensesByDate
            .putIfAbsent(expense.budgetDate, () => <DailyExpense>[])
            .add(expense);
      }

      final allDates = <String>{
        ...budgetsByDate.keys,
        ...expensesByDate.keys,
      }.toList()
        ..sort((String a, String b) => b.compareTo(a));

      return allDates
          .map(
            (String date) => DailyBudgetRecap(
              budgetDate: date,
              budget: budgetsByDate[date],
              expenses: List<DailyExpense>.unmodifiable(
                expensesByDate[date] ?? const <DailyExpense>[],
              ),
            ),
          )
          .toList(growable: false);
    } on BudgetStorageException {
      rethrow;
    } catch (error) {
      throw BudgetStorageException(
        'Gagal memuat riwayat saldo harian dari penyimpanan lokal.',
        error,
      );
    }
  }

  /// Memastikan tabel `daily_budgets` dan `daily_expenses` mendukung isolasi
  /// multi-akun berbasis `user_id` sesuai `docs/ARCHITECTURE.md` bagian 5.1–5.2,
  /// termasuk kompatibilitas mundur apabila `SqliteHelper` masih versi 1.
  Future<Database> _getPreparedDatabase() async {
    final db = await _sqliteHelper.database;
    if (identical(_verifiedSchemaDb, db) && db.isOpen) {
      return db;
    }

    await _ensureMultiUserSchema(db);
    _verifiedSchemaDb = db;
    return db;
  }

  Future<void> _ensureMultiUserSchema(Database db) async {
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
    final hasExpensesUserId = expenseColumns.any(
      (Map<String, Object?> col) => col['name'] == 'user_id',
    );

    if (!hasExpensesUserId) {
      await db.transaction((Transaction txn) async {
        await txn.execute('''
          CREATE TABLE ${SqliteHelper.tableDailyExpenses}_v2 (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            budget_date TEXT NOT NULL,
            warung_name TEXT NOT NULL,
            menu_name TEXT NOT NULL,
            amount INTEGER NOT NULL,
            meal_session TEXT NOT NULL,
            note TEXT,
            created_at TEXT NOT NULL
          )
        ''');

        await txn.execute(
          '''
          INSERT INTO ${SqliteHelper.tableDailyExpenses}_v2 (
            id,
            user_id,
            budget_date,
            warung_name,
            menu_name,
            amount,
            meal_session,
            note,
            created_at
          )
          SELECT
            id,
            ?,
            budget_date,
            warung_name,
            menu_name,
            amount,
            meal_session,
            note,
            created_at
          FROM ${SqliteHelper.tableDailyExpenses}
          ''',
          <Object>[_legacyUserId],
        );

        await txn.execute('DROP TABLE ${SqliteHelper.tableDailyExpenses}');
        await txn.execute(
          'ALTER TABLE ${SqliteHelper.tableDailyExpenses}_v2 '
          'RENAME TO ${SqliteHelper.tableDailyExpenses}',
        );
      });
    }

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_daily_expenses_user_date
      ON ${SqliteHelper.tableDailyExpenses} (user_id, budget_date)
    ''');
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
