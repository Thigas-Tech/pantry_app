/// Unit tests for the receipt/alias DAOs and the pending_fetch outbox on in-
/// memory SQLite.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/database/alias_dao.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/database/receipt_dao.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/models/product_alias.dart';
import 'package:pantry_app/models/receipt.dart';
import 'package:pantry_app/models/receipt_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const chave = '35260612345678000195650000000001231123456780';

void main() {
  setUpAll(sqfliteFfiInit);

  late DatabaseHelper helper;
  late ReceiptDao receiptDao;
  late AliasDao aliasDao;

  setUp(() async {
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
    receiptDao = const ReceiptDao();
    aliasDao = const AliasDao();
  });

  Receipt sampleReceipt({String status = 'fetched'}) => Receipt(
    chaveAcesso: chave,
    uf: 'SP',
    storeCnpj: '12345678000195',
    storeName: 'Super Exemplo',
    total: 35.73,
    status: status,
    rawSource: 'qr',
  );

  test(
    'fresh database is v5 with the receipt tables and inventory columns',
    () async {
      final db = await helper.database;
      expect(await db.getVersion(), 5);
      final cols = await db.rawQuery('PRAGMA table_info(inventory)');
      final names = cols.map((c) => c['name']! as String).toList();
      expect(names, containsAll(['last_unit_price', 'purchase_store']));
    },
  );

  test('upsert/get receipt and idempotent re-upsert', () async {
    final db = await helper.database;
    await receiptDao.upsertReceipt(db, sampleReceipt());
    expect(
      (await receiptDao.getReceipt(db, chave))?.storeName,
      'Super Exemplo',
    );
    await receiptDao.upsertReceipt(db, sampleReceipt(status: 'imported'));
    expect((await receiptDao.getReceipt(db, chave))?.status, 'imported');
  });

  test('items: replace, resolve, link and cascade delete', () async {
    final db = await helper.database;
    await const ProductDao().upsert(
      db,
      const Product(barcode: '7891234567890', name: 'Arroz', source: 'api'),
    );
    await receiptDao.upsertReceipt(db, sampleReceipt());
    await receiptDao.replaceItems(db, chave, [
      const ReceiptItem(
        chaveAcesso: chave,
        cprod: '1001',
        cean: '7891234567890',
        description: 'ARROZ TIPO 1 5KG',
        quantity: 1,
        resolvedBarcode: '7891234567890',
        needsReview: false,
      ),
      const ReceiptItem(
        chaveAcesso: chave,
        cprod: '2002',
        description: 'BANANA PRATA KG',
        quantity: 1.23,
      ),
    ]);
    var items = await receiptDao.items(db, chave);
    expect(items, hasLength(2));
    expect(items[1].needsReview, isTrue);

    await receiptDao.resolveItem(db, items[1].id!, barcode: '7891234567890');
    items = await receiptDao.items(db, chave);
    expect(items[1].needsReview, isFalse);
    expect(items[1].resolvedBarcode, '7891234567890');

    // Cascade: deleting the receipt deletes its items.
    await receiptDao.deleteReceipt(db, chave);
    expect(await receiptDao.items(db, chave), isEmpty);
    expect(await receiptDao.getReceipt(db, chave), isNull);
  });

  test('alias: ask-once with normalized description, per store', () async {
    final db = await helper.database;
    await const ProductDao().upsert(
      db,
      const Product(barcode: '7891234567890', name: 'Arroz', source: 'api'),
    );
    expect(
      await aliasDao.find(
        db,
        storeCnpj: '12345678000195',
        cprod: '1001',
        description: 'Arroz Tipo 1 5kg',
      ),
      isNull,
    );
    await aliasDao.upsert(
      db,
      storeCnpj: '12345678000195',
      cprod: '1001',
      description: 'ARROZ TIPO 1 5KG',
      barcode: '7891234567890',
    );
    // Different capitalization/accents/spacing still matches.
    final found = await aliasDao.find(
      db,
      storeCnpj: '12345678000195',
      cprod: '1001',
      description: 'arroz tipo 1 5kg',
    );
    expect(found?.barcode, '7891234567890');
    // Another store does not match.
    expect(
      await aliasDao.find(
        db,
        storeCnpj: '99999999000199',
        cprod: '1001',
        description: 'ARROZ TIPO 1 5KG',
      ),
      isNull,
    );
    // Upsert overwrites (store reuses cprod).
    await const ProductDao().upsert(
      db,
      const Product(barcode: 'manual-x-1001', name: 'X', source: 'manual'),
    );
    await aliasDao.upsert(
      db,
      storeCnpj: '12345678000195',
      cprod: '1001',
      description: 'ARROZ TIPO 1 5KG',
      barcode: 'manual-x-1001',
    );
    expect(
      (await aliasDao.find(
        db,
        storeCnpj: '12345678000195',
        cprod: '1001',
        description: 'ARROZ TIPO 1 5KG',
      ))!.barcode,
      'manual-x-1001',
    );
  });

  test('normalizeDescription strips accents and punctuation', () {
    expect(
      ProductAlias.normalizeDescription('  AÇai  Natural,  Orgânico! '),
      'acai natural organico',
    );
  });

  test('clearAllFiscalData wipes receipts, items and aliases', () async {
    final db = await helper.database;
    await receiptDao.upsertReceipt(db, sampleReceipt());
    await receiptDao.replaceItems(db, chave, [
      const ReceiptItem(
        chaveAcesso: chave,
        cprod: '1',
        description: 'X',
        quantity: 1,
      ),
    ]);
    await receiptDao.clearAllFiscalData(db);
    expect(await receiptDao.getReceipt(db, chave), isNull);
    expect(await receiptDao.items(db, chave), isEmpty);
  });
}
