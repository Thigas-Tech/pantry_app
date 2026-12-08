import 'package:pantry_app/database/inventories_dao.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Singleton access to the app's SQLite database.
///
/// The database is created with the frozen v1 baseline schema (see
/// _createBaseline) and upgraded through onUpgrade. Foreign keys are
/// always enabled so cascade rules apply.
class DatabaseHelper {
  /// Creates the helper. Pass [databaseFactory] to inject a factory in tests
  /// (for example sqflite_common_ffi) and [inMemory] for a throwaway database.
  DatabaseHelper({DatabaseFactory? databaseFactory, bool inMemory = false})
    : _databaseFactory = databaseFactory,
      _inMemory = inMemory;

  static const String _databaseName = 'pantry_app.db';
  static const int _databaseVersion = 1;

  final DatabaseFactory? _databaseFactory;
  final bool _inMemory;
  Database? _database;

  /// The open database, creating it on first access.
  Future<Database> get database async {
    final db = _database;
    if (db != null && db.isOpen) return db;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final factory = _databaseFactory ?? databaseFactory;
    final path = _inMemory
        ? inMemoryDatabasePath
        : join(await factory.getDatabasesPath(), _databaseName);
    logInfo('Opening database at $path');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onCreate: (db, version) async {
          await _createBaseline(db);
          await const InventoriesDao().seedDefault(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          logWarning('Upgrading database from $oldVersion to $newVersion');
          // The baseline is the only schema so far; future migrations go here.
        },
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
  }

  /// Creates the frozen v1 baseline schema: five tables and their indexes.
  Future<void> _createBaseline(Database db) async {
    await db.execute('''
      CREATE TABLE products (
        barcode TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        brand TEXT,
        image_url TEXT,
        category TEXT,
        quantity TEXT,
        ingredients TEXT,
        serving_size TEXT,
        energy_kcal REAL,
        protein_g REAL,
        carbs_g REAL,
        fat_g REAL,
        fiber_g REAL,
        salt_g REAL,
        nutriscore_grade TEXT,
        source TEXT NOT NULL DEFAULT 'api',
        last_synced INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE inventories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE inventory (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        barcode TEXT NOT NULL,
        inventory_id INTEGER NOT NULL,
        quantity REAL DEFAULT 1,
        unit TEXT DEFAULT 'pieces',
        expiry_date TEXT,
        location TEXT DEFAULT 'pantry',
        notes TEXT,
        date_added INTEGER,
        FOREIGN KEY(barcode) REFERENCES products(barcode),
        FOREIGN KEY(inventory_id) REFERENCES inventories(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE shopping_list (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        inventory_id INTEGER NOT NULL,
        label TEXT NOT NULL,
        barcode TEXT,
        quantity REAL DEFAULT 1,
        unit TEXT DEFAULT 'pieces',
        purchased INTEGER DEFAULT 0,
        sort_order INTEGER DEFAULT 0,
        FOREIGN KEY(inventory_id) REFERENCES inventories(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE scan_history (
        barcode TEXT PRIMARY KEY,
        scanned_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_inventory_pantry ON inventory(inventory_id)',
    );
    await db.execute(
      'CREATE INDEX idx_inventory_barcode ON inventory(barcode)',
    );
    await db.execute(
      'CREATE INDEX idx_shopping_pantry ON shopping_list( '
      'inventory_id, purchased, sort_order)',
    );
    logInfo('Baseline schema created (version $_databaseVersion)');
  }

  /// Closes the database. Mainly used by tests.
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
