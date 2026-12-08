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
  /// (for example sqflite_common_ffi), [inMemory] for a throwaway database,
  /// and [databasePath] to override the database file location.
  DatabaseHelper({
    DatabaseFactory? databaseFactory,
    bool inMemory = false,
    String? databasePath,
  }) : _databaseFactory = databaseFactory,
       _inMemory = inMemory,
       _databasePath = databasePath;

  static const String _databaseName = 'pantry_app.db';
  static const int _databaseVersion = 5;

  final DatabaseFactory? _databaseFactory;
  final bool _inMemory;
  final String? _databasePath;
  Database? _database;

  /// The on-disk path of the database file (resolving the default
  /// databases directory when no override was given).
  Future<String> resolveDatabasePath() async {
    if (_inMemory) return inMemoryDatabasePath;
    final factory = _databaseFactory ?? databaseFactory;
    return _databasePath ??
        join(await factory.getDatabasesPath(), _databaseName);
  }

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
        : _databasePath ??
              join(await factory.getDatabasesPath(), _databaseName);
    logInfo('Opening database at $path');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onCreate: (db, version) async {
          await _createBaseline(db);
          await _applyMigrations(db, 1, version);
          await const InventoriesDao().seedDefault(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          logWarning('Upgrading database from $oldVersion to $newVersion');
          await _applyMigrations(db, oldVersion, newVersion);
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
    logInfo('Baseline schema created (version 1)');
  }

  /// Applies schema migrations step by step from [oldVersion] to
  /// [newVersion]. Never edit an already-shipped step; add a new one.
  Future<void> _applyMigrations(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      // v2: protobuf payload + HTTP ETag for the product cache.
      await db.execute('ALTER TABLE products ADD COLUMN etag TEXT');
      await db.execute('ALTER TABLE products ADD COLUMN payload BLOB');
      logInfo('Migrated schema to version 2 (products.etag, products.payload)');
    }
    if (oldVersion < 3) {
      // v3: stores + price history. The barcode column of price_entries
      // intentionally has no FK to products: prices outlive cache flushes.
      await db.execute('''
        CREATE TABLE stores (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE COLLATE NOCASE,
          cnpj TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE price_entries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          barcode TEXT NOT NULL,
          store_id INTEGER NOT NULL REFERENCES stores(id),
          store_name TEXT NOT NULL,
          price REAL NOT NULL,
          currency TEXT NOT NULL DEFAULT 'BRL',
          purchased_at INTEGER NOT NULL,
          quantity REAL,
          unit TEXT,
          discount REAL,
          receipt_image_path TEXT,
          inventory_id INTEGER REFERENCES inventories(id),
          sync_status TEXT NOT NULL DEFAULT 'local_only',
          remote_id TEXT
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_price_entries_barcode '
        'ON price_entries(barcode, purchased_at)',
      );
      await db.execute(
        'CREATE INDEX idx_price_entries_store ON price_entries(store_id)',
      );
      logInfo('Migrated schema to version 3 (stores, price_entries)');
    }
    if (oldVersion < 4) {
      // v4: offline outbox for in-app feedback reports.
      await db.execute('''
        CREATE TABLE feedback_queue (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          diagnostics TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          attempts INTEGER NOT NULL DEFAULT 0,
          last_attempt_at INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL
        )
      ''');
      logInfo('Migrated schema to version 4 (feedback_queue)');
    }
    if (oldVersion < 5) {
      // v5: NFC-e fiscal receipts, their items and per-store product aliases
      // (ask-once mapping for receipt items). The full QR URL is never
      // persisted — only the 44-digit access key — because the URL can carry
      // the consumer's CPF (cDest/idDest).
      await db.execute('''
        CREATE TABLE receipts (
          chave_acesso TEXT PRIMARY KEY,
          uf TEXT NOT NULL,
          store_cnpj TEXT,
          store_name TEXT,
          emitted_at INTEGER,
          total REAL,
          status TEXT NOT NULL DEFAULT 'pending_fetch',
          raw_source TEXT,
          error_message TEXT,
          fetched_at INTEGER,
          inventory_id INTEGER REFERENCES inventories(id)
        )
      ''');
      await db.execute('''
        CREATE TABLE receipt_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          chave_acesso TEXT NOT NULL
            REFERENCES receipts(chave_acesso) ON DELETE CASCADE,
          cprod TEXT NOT NULL,
          cean TEXT,
          description TEXT NOT NULL,
          quantity REAL NOT NULL,
          unit TEXT,
          unit_price REAL,
          total_price REAL,
          resolved_barcode TEXT REFERENCES products(barcode),
          needs_review INTEGER NOT NULL DEFAULT 1,
          inventory_item_id INTEGER REFERENCES inventory(id) ON DELETE SET NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_receipt_items_chave ON receipt_items(chave_acesso)',
      );
      await db.execute('''
        CREATE TABLE product_aliases (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          store_cnpj TEXT NOT NULL,
          cprod TEXT NOT NULL,
          description_norm TEXT NOT NULL,
          barcode TEXT NOT NULL REFERENCES products(barcode),
          created_at INTEGER NOT NULL,
          UNIQUE(store_cnpj, cprod, description_norm)
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_aliases_lookup ON product_aliases( '
        'store_cnpj, cprod, description_norm)',
      );
      // Last paid price + store on pantry items (no FK: ALTER TABLE cannot
      // add references in SQLite).
      await db.execute('ALTER TABLE inventory ADD COLUMN last_unit_price REAL');
      await db.execute('ALTER TABLE inventory ADD COLUMN purchase_store TEXT');
      logInfo(
        'Migrated schema to version 5 (receipts, receipt_items, '
        'product_aliases)',
      );
    }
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
