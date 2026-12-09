/// Unit tests for price-entry DAO aggregations (latest per store, cheapest,
/// monthly spend) on in-memory SQLite.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/price_entry_dao.dart';
import 'package:pantry_app/database/store_dao.dart';
import 'package:pantry_app/models/price_entry.dart';
import 'package:pantry_app/models/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper helper;
  late StoreDao storeDao;
  late PriceEntryDao priceDao;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
    storeDao = const StoreDao();
    priceDao = const PriceEntryDao();
  });

  Future<Store> seedStore(String name) async {
    final db = await helper.database;
    return storeDao.upsertByName(db, name);
  }

  Future<PriceEntry> seedEntry(
    Store store,
    String barcode,
    double price,
    int purchasedAt, {
    double? quantity,
    double? discount,
    String syncStatus = 'local_only',
  }) async {
    final db = await helper.database;
    return priceDao.insert(
      db,
      PriceEntry(
        barcode: barcode,
        storeId: store.id,
        storeName: store.name,
        price: price,
        purchasedAt: purchasedAt,
        quantity: quantity,
        syncStatus: syncStatus,
        discount: discount,
      ),
    );
  }

  group('StoreDao', () {
    test('upsertByName is case-insensitive and fills cnpj later', () async {
      final db = await helper.database;
      final a = await storeDao.upsertByName(db, 'Mercado Bom');
      final b = await storeDao.upsertByName(db, 'mercado bom');
      expect(b.id, a.id);
      final withCnpj = await storeDao.upsertByName(
        db,
        'MERCADO BOM',
        cnpj: '12.345.678/0001-90',
      );
      expect(withCnpj.id, a.id);
      expect(withCnpj.cnpj, '12.345.678/0001-90');
      expect(await storeDao.listAll(db), hasLength(1));
    });
  });

  group('PriceEntryDao', () {
    test('listForBarcode returns newest first', () async {
      final store = await seedStore('Loja A');
      await seedEntry(store, '111', 5, 1700000000000);
      await seedEntry(store, '111', 4, 1700000100000);
      await seedEntry(store, '222', 9, 1700000200000);
      final db = await helper.database;
      final list = await priceDao.listForBarcode(db, '111');
      expect(list, hasLength(2));
      expect(list.first.price, 4);
      expect(list.last.price, 5);
    });

    test(
      'latestPerStore returns one entry per store, cheapest first',
      () async {
        final cheap = await seedStore('Barato');
        final expensive = await seedStore('Caro');
        await seedEntry(cheap, '111', 3, 1700000000000);
        await seedEntry(expensive, '111', 8, 1700000000000);
        await seedEntry(expensive, '111', 7, 1700000100000); // newer at Caro
        final db = await helper.database;
        final latest = await priceDao.latestPerStore(db, '111');
        expect(latest, hasLength(2));
        expect(latest.first.storeName, 'Barato');
        expect(latest.first.price, 3);
      },
    );

    test('cheapestStore normalizes by package quantity', () async {
      final store = await seedStore('Loja');
      // 2 L at 10 -> 5/L beats 1 L at 6 -> 6/L.
      await seedEntry(store, '111', 10, 1700000000000, quantity: 2);
      await seedEntry(store, '111', 6, 1700000100000, quantity: 1);
      final db = await helper.database;
      final best = await priceDao.cheapestStore(db, '111');
      expect(best, isNotNull);
      expect(best!.price, 10);
      expect(best.pricePerUnit, 5);
    });

    test('monthlySpending groups by month and subtracts discounts', () async {
      final store = await seedStore('Loja');
      // 2023-11-14 and 2023-11-20, and 2023-12-01.
      await seedEntry(store, '1', 10, 1700000000000);
      await seedEntry(store, '1', 5, 1700500000000, discount: 1);
      await seedEntry(store, '1', 7, 1701400000000);
      final db = await helper.database;
      final rows = await priceDao.monthlySpending(db);
      expect(rows, hasLength(2));
      expect(rows.first['ym'], '2023-11');
      expect(rows.first['total'], 14); // 10 + (5 - 1)
      expect(rows.last['ym'], '2023-12');
      expect(rows.last['total'], 7);
    });

    test('deleteStaleSynced preserves pending entries', () async {
      final store = await seedStore('Loja');
      await seedEntry(store, '1', 1, 1000, syncStatus: 'synced');
      await seedEntry(store, '1', 2, 1000, syncStatus: 'pending');
      final db = await helper.database;
      final removed = await priceDao.deleteStaleSynced(db, 2000);
      expect(removed, 1);
      final remaining = await priceDao.listForBarcode(db, '1');
      expect(remaining, hasLength(1));
      expect(remaining.first.syncStatus, 'pending');
    });
  });
}
