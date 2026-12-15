import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Helper singleton untuk manajemen database SQLite lokal (`sqflite`).
///
/// Hanya boleh diakses melalui lapisan `Repository` (dilarang dipanggil
/// langsung dari file `*_screen.dart`).
class SqliteHelper {
  SqliteHelper._internal();

  /// Instance tunggal [SqliteHelper].
  static final SqliteHelper instance = SqliteHelper._internal();

  static const String databaseName = 'warung_kere_hore.db';
  static const int databaseVersion = 1;

  /// Nama tabel SQLite lokal sesuai spesifikasi `docs/ARCHITECTURE.md`.
  static const String tableDailyBudgets = 'daily_budgets';
  static const String tableDailyExpenses = 'daily_expenses';
  static const String tableOfflineWarungDrafts = 'offline_warung_drafts';

  Database? _database;
  Future<Database>? _openingFuture;

  /// Mengembalikan koneksi aktif [Database], atau menginisialisasi bila belum dibuka.
  Future<Database> get database async {
    final existingDb = _database;
    if (existingDb != null && existingDb.isOpen) {
      return existingDb;
    }

    _openingFuture ??= _initDatabase();
    try {
      final db = await _openingFuture!;
      _database = db;
      return db;
    } finally {
      _openingFuture = null;
    }
  }

  Future<Database> _initDatabase() async {
    final dbDirectory = await getDatabasesPath();
    final dbPath = p.join(dbDirectory, databaseName);

    return openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableDailyBudgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        budget_date TEXT NOT NULL UNIQUE,
        total_budget INTEGER NOT NULL,
        meal_target INTEGER NOT NULL,
        max_per_meal INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableDailyExpenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        budget_date TEXT NOT NULL,
        warung_name TEXT NOT NULL,
        menu_name TEXT NOT NULL,
        amount INTEGER NOT NULL,
        meal_session TEXT NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_daily_expenses_budget_date
      ON $tableDailyExpenses (budget_date)
    ''');

    await db.execute('''
      CREATE TABLE $tableOfflineWarungDrafts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        halal_status TEXT NOT NULL,
        price_min INTEGER NOT NULL,
        price_max INTEGER NOT NULL,
        menus_json TEXT NOT NULL,
        address_landmark TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        local_photo_path TEXT,
        last_sync_error TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  /// Menutup koneksi database SQLite lokal jika sedang terbuka.
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
