/// Unit tests for the core DAOs (inventory, products, pantries, shopping list,
/// scan history) against in-memory SQLite.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/inventories_dao.dart';
import 'package:pantry_app/database/inventory_dao.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/database/scan_history_dao.dart';
import 'package:pantry_app/database/shopping_list_dao.dart';
import 'package:pantry_app/models/inventory_item.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/models/shopping_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper helper;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
  });

  Future<void> seedProduct(String barcode, {String source = 'api'}) async {
    final db = await helper.database;
    await const ProductDao().upsert(
      db,
      Product(barcode: barcode, name: 'Product $barcode', source: source),
    );
  }

  group('baseline schema', () {
    test('seeds the default Home pantry', () async {
      final db = await helper.database;
      final pantries = await const InventoriesDao().listAll(db);
      expect(pantries, hasLength(1));
      expect(pantries.first.name, 'Home');
    });
  });

  group('ProductDao', () {
    test('upsert and getByBarcode round trip', () async {
      await seedProduct('123');
      final db = await helper.database;
      final product = await const ProductDao().getByBarcode(db, '123');
      expect(product, isNotNull);
      expect(product!.name, 'Product 123');
      expect(product.source, 'api');
    });

    test('getByBarcode returns null for unknown barcode', () async {
      final db = await helper.database;
      expect(await const ProductDao().getByBarcode(db, 'nope'), isNull);
    });

    test('search matches name case-insensitively', () async {
      await seedProduct('1');
      final db = await helper.database;
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: '2',
          name: 'Milk',
          brand: ' DairyCo',
          source: 'api',
        ),
      );
      final results = await const ProductDao().search(db, 'milk');
      expect(results.map((p) => p.barcode), ['2']);
    });

    test('pruneStaleCache keeps manual and referenced products', () async {
      final db = await helper.database;
      final now = DateTime.now().millisecondsSinceEpoch;
      await const ProductDao().upsert(
        db,
        Product(
          barcode: 'stale',
          name: 'Old',
          source: 'api',
          lastSynced: now - 100 * 86400000,
        ),
      );
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: 'manual1',
          name: 'Mine',
          source: 'manual',
          lastSynced: 0,
        ),
      );
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: 'used',
          name: 'Used',
          source: 'api',
          lastSynced: 0,
        ),
      );
      await const InventoriesDao().seedDefault(db);
      await const InventoryDao().add(
        db,
        const InventoryItem(id: 0, barcode: 'used', inventoryId: 1),
      );
      final removed = await const ProductDao().pruneStaleCache(
        db,
        now - 60 * 86400000,
      );
      expect(removed, 1);
      expect(await const ProductDao().getByBarcode(db, 'stale'), isNull);
      expect(await const ProductDao().getByBarcode(db, 'manual1'), isNotNull);
      expect(await const ProductDao().getByBarcode(db, 'used'), isNotNull);
    });
  });

  group('InventoryDao', () {
    test('add, list, update, delete round trip', () async {
      final db = await helper.database;
      await const InventoriesDao().seedDefault(db);
      await seedProduct('111');
      final id = await const InventoryDao().add(
        db,
        const InventoryItem(
          id: 0,
          barcode: '111',
          inventoryId: 1,
          quantity: 2,
          expiryDate: '2030-01-01',
          location: 'fridge',
        ),
      );
      final entries = await const InventoryDao().listByInventory(db, 1);
      expect(entries, hasLength(1));
      expect(entries.first.item.id, id);
      expect(entries.first.product.name, 'Product 111');
      expect(entries.first.item.expiryDate, '2030-01-01');

      await const InventoryDao().update(
        db,
        entries.first.item.copyWith(quantity: 5),
      );
      final updated = await const InventoryDao().getEntryById(db, id);
      expect(updated!.item.quantity, 5);

      final deleted = await const InventoryDao().deleteAndReturn(db, id);
      expect(deleted, isNotNull);
      expect(await const InventoryDao().listByInventory(db, 1), isEmpty);
    });
  });

  group('ShoppingListDao', () {
    test('add assigns increasing sort order; toggle purchased', () async {
      final db = await helper.database;
      await const InventoriesDao().seedDefault(db);
      const dao = ShoppingListDao();
      final id1 = await dao.add(
        db,
        const ShoppingItem(id: 0, inventoryId: 1, label: 'Eggs'),
      );
      final id2 = await dao.add(
        db,
        const ShoppingItem(id: 0, inventoryId: 1, label: 'Milk'),
      );
      var items = await dao.listByInventory(db, 1);
      expect(items.map((i) => i.label), ['Eggs', 'Milk']);
      expect(items.first.sortOrder, lessThan(items.last.sortOrder));

      await dao.setPurchased(db, id1, purchased: true);
      expect(await dao.countUnpurchased(db, 1), 1);
      items = await dao.listByInventory(db, 1);
      expect(items.first.label, 'Milk'); // unpurchased sorts first
      expect(items.last.purchased, isTrue); // purchased sorts last
      expect(items.last.label, 'Eggs');

      await dao.clearPurchased(db, 1);
      expect(await dao.listByInventory(db, 1), hasLength(1));
      expect(id2, isNonZero);
    });
  });

  group('ScanHistoryDao', () {
    test('records and trims to 50 entries', () async {
      final db = await helper.database;
      const dao = ScanHistoryDao();
      for (var i = 0; i < 60; i++) {
        await dao.record(db, 'b$i');
        // Ensure strictly increasing timestamps.
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      final recent = await dao.listRecent(db);
      expect(recent.length, ScanHistoryDao.maxEntries);
      expect(recent.first.barcode, 'b59');
    });
  });
}
