/// Migration tests: a database created at each old version upgrades to the
/// current schema without data loss (sqflite_common_ffi).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/price_entry_dao.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/database/store_dao.dart';
import 'package:pantry_app/models/price_entry.dart';
import 'package:pantry_app/models/product.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  group('v1 -> v2 migration', () {
    test('adds etag and payload columns to an existing v1 database', () async {
      // Simulate a v1 install on a real file: create the products table
      // without the v2 columns at version 1, close, then reopen through
      // DatabaseHelper (v2) which must run onUpgrade.
      final factory = databaseFactoryFfi;
      final path = await factory.getDatabasesPath().then(
        (dir) => '$dir/migration_test.db',
      );
      await factory.deleteDatabase(path);
      addTearDown(() => factory.deleteDatabase(path));
      var db = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            // The real v1 baseline products table (without v2 columns).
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
            // v1 also had pantries + items; the v5 step ALTERs inventory.
            await db.execute(
              'CREATE TABLE inventories ('
              ' id INTEGER PRIMARY KEY AUTOINCREMENT,'
              ' name TEXT NOT NULL, created_at INTEGER NOT NULL)',
            );
            await db.execute('''
              CREATE TABLE inventory (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                barcode TEXT NOT NULL,
                inventory_id INTEGER NOT NULL,
                quantity REAL DEFAULT 1
              )
            ''');
            await db.insert('products', {
              'barcode': '111',
              'name': 'Legacy product',
              'source': 'api',
              'last_synced': 123,
            });
          },
        ),
      );
      await db.close();

      // Reopen the same file through DatabaseHelper, which must run onUpgrade.
      final helper = DatabaseHelper(
        databaseFactory: factory,
        databasePath: path,
      );
      addTearDown(helper.close);
      db = await helper.database;

      // v2 columns exist and the legacy row is still readable via fallback.
      final product = await const ProductDao().getByBarcode(db, '111');
      expect(product, isNotNull);
      expect(product!.name, 'Legacy product');
      expect(product.lastSynced, 123);

      // New writes go through the protobuf payload.
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: '222',
          name: 'New product',
          source: 'manual',
          etag: '"w/xyz"',
        ),
      );
      final row = await db.query(
        'products',
        where: 'barcode = ?',
        whereArgs: ['222'],
      );
      expect(row.first['payload'], isA<List<int>>());
      expect(row.first['etag'], '"w/xyz"');
      final decoded = await const ProductDao().getByBarcode(db, '222');
      expect(decoded!.etag, '"w/xyz"');
      expect(decoded.source, 'manual');
    });
  });

  group('v2 -> v3 migration', () {
    test(
      'adds stores and price_entries tables to an existing v2 database',
      () async {
        final factory = databaseFactoryFfi;
        final path = await factory.getDatabasesPath().then(
          (dir) => '$dir/migration_v3_test.db',
        );
        await factory.deleteDatabase(path);
        addTearDown(() => factory.deleteDatabase(path));
        var db = await factory.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 2,
            onCreate: (db, version) async {
              await db.execute(
                'CREATE TABLE products (barcode TEXT PRIMARY KEY, name TEXT)',
              );
              // Needed because price_entries has a FK to inventories.
              await db.execute(
                'CREATE TABLE inventories ('
                ' id INTEGER PRIMARY KEY AUTOINCREMENT,'
                ' name TEXT NOT NULL, created_at INTEGER NOT NULL)',
              );
              // The v5 step ALTERs inventory (last_unit_price/purchase_store).
              await db.execute('''
                CREATE TABLE inventory (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  barcode TEXT NOT NULL,
                  inventory_id INTEGER NOT NULL,
                  quantity REAL DEFAULT 1
                )
              ''');
            },
          ),
        );
        await db.close();

        final helper = DatabaseHelper(
          databaseFactory: factory,
          databasePath: path,
        );
        addTearDown(helper.close);
        db = await helper.database;

        final store = await const StoreDao().upsertByName(db, 'Mercado Bom');
        final entry = await const PriceEntryDao().insert(
          db,
          PriceEntry(
            barcode: '123',
            storeId: store.id,
            storeName: store.name,
            price: 4.99,
            purchasedAt: 1700000000000,
            quantity: 1,
            unit: 'L',
          ),
        );
        expect(entry.id, isNotNull);
        final history = await const PriceEntryDao().listForBarcode(db, '123');
        expect(history, hasLength(1));
        expect(history.first.price, 4.99);
      },
    );
  });

  group('v4 -> v5 migration (NFC-e receipts)', () {
    test(
      'adds receipts, receipt_items, product_aliases and inventory price cols',
      () async {
        final factory = databaseFactoryFfi;
        final path = await factory.getDatabasesPath().then(
          (dir) => '$dir/migration_v5_test.db',
        );
        await factory.deleteDatabase(path);
        addTearDown(() => factory.deleteDatabase(path));
        var db = await factory.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 4,
            onCreate: (db, version) async {
              await db.execute(
                'CREATE TABLE products (barcode TEXT PRIMARY KEY, name TEXT)',
              );
              await db.execute(
                'CREATE TABLE inventories ('
                ' id INTEGER PRIMARY KEY AUTOINCREMENT,'
                ' name TEXT NOT NULL, created_at INTEGER NOT NULL)',
              );
              await db.execute('''
                CREATE TABLE inventory (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  barcode TEXT NOT NULL,
                  inventory_id INTEGER NOT NULL,
                  quantity REAL DEFAULT 1
                )
              ''');
              await db.execute(
                'CREATE TABLE feedback_queue ('
                ' id INTEGER PRIMARY KEY AUTOINCREMENT,'
                ' type TEXT NOT NULL, title TEXT NOT NULL,'
                ' description TEXT NOT NULL, diagnostics TEXT,'
                " status TEXT NOT NULL DEFAULT 'pending',"
                ' attempts INTEGER NOT NULL DEFAULT 0,'
                ' last_attempt_at INTEGER, created_at INTEGER NOT NULL)',
              );
            },
          ),
        );
        await db.close();

        final helper = DatabaseHelper(
          databaseFactory: factory,
          databasePath: path,
        );
        addTearDown(helper.close);
        db = await helper.database;
        expect(await db.getVersion(), 5);

        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table'",
        );
        final names = tables.map((t) => t['name']! as String).toList();
        expect(
          names,
          containsAll(['receipts', 'receipt_items', 'product_aliases']),
        );
        final invCols = await db.rawQuery('PRAGMA table_info(inventory)');
        final invNames = invCols.map((c) => c['name']! as String).toList();
        expect(invNames, containsAll(['last_unit_price', 'purchase_store']));
      },
    );
  });

  group('ProductDao protobuf payload', () {
    test('upsert stores payload and getByBarcode decodes it', () async {
      final helper = DatabaseHelper(
        databaseFactory: databaseFactoryFfi,
        inMemory: true,
      );
      addTearDown(helper.close);
      final db = await helper.database;
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: '333',
          name: 'Proto product',
          source: 'api',
          energyKcal: 99,
          etag: '"e1"',
        ),
      );
      final product = await const ProductDao().getByBarcode(db, '333');
      expect(product!.name, 'Proto product');
      expect(product.energyKcal, 99);
      expect(product.etag, '"e1"');
    });
  });
}
