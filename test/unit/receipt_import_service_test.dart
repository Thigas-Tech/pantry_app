/// Unit tests for the receipt import service with a mocked NfceClient:
/// idempotency, ask-once aliases, offline path and undo.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pantry_app/database/alias_dao.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/database/receipt_dao.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/services/nfce_client.dart';
import 'package:pantry_app/services/receipt_import_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockNfceClient extends Mock implements NfceClient {}

const chave = '35260612345678000195650000000001231123456780';
const qrUrl =
    'https://www.nfce.fazenda.sp.gov.br/NFCE-COM.aspx?chNFe=$chave'
    '&nVersao=100&tpAmb=1';

void main() {
  setUpAll(sqfliteFfiInit);

  late DatabaseHelper helper;
  late _MockNfceClient client;
  late ReceiptImportService service;

  setUp(() async {
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);
    client = _MockNfceClient();
    service = ReceiptImportService(client: client);
  });

  String fixtureXml() =>
      File('test/fixtures/nfce_exemplo.xml').readAsStringSync();

  test(
    'full flow: QR -> fetch XML -> store fetched with resolved items',
    () async {
      when(
        () => client.fetchQrUrl(any()),
      ).thenAnswer((_) async => fixtureXml());
      final db = await helper.database;
      // Pre-cache the cEAN product so item 1 resolves by barcode.
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: '7891234567890',
          name: 'Arroz 5kg',
          source: 'api',
        ),
      );

      final receipt = await service.fetchAndStore(
        db,
        qrRaw: qrUrl,
        online: true,
      );
      expect(receipt.status, 'fetched');
      expect(receipt.storeName, 'Super Exemplo');

      final items = await const ReceiptDao().items(db, chave);
      expect(items, hasLength(2));
      expect(items[0].resolvedBarcode, '7891234567890');
      expect(items[0].needsReview, isFalse);
      // 'SEM GTIN' item is not resolved.
      expect(items[1].needsReview, isTrue);
      expect(items[1].resolvedBarcode, isNull);

      // Idempotent: second scan returns the stored receipt without refetching.
      final again = await service.fetchAndStore(db, qrRaw: qrUrl, online: true);
      expect(again.chaveAcesso, chave);
      verify(() => client.fetchQrUrl(any())).called(1);
    },
  );

  test('offline stores pending_fetch without fetching', () async {
    final db = await helper.database;
    final receipt = await service.fetchAndStore(
      db,
      qrRaw: qrUrl,
      online: false,
    );
    expect(receipt.status, 'pending_fetch');
    verifyNever(() => client.fetchQrUrl(any()));
    // flushPending retries via the chave-only URL.
    when(
      () => client.fetchByChave(any()),
    ).thenAnswer((_) async => fixtureXml());
    expect(await service.flushPending(db), 1);
    expect((await const ReceiptDao().getReceipt(db, chave))?.status, 'fetched');
  });

  test('404 marks the receipt as error (not retried)', () async {
    when(() => client.fetchQrUrl(any())).thenThrow(
      const NfceFetchException(NfceFetchError.notFound, statusCode: 404),
    );
    final db = await helper.database;
    final receipt = await service.fetchAndStore(db, qrRaw: qrUrl, online: true);
    expect(receipt.status, 'error');
    expect(receipt.errorMessage, 'notFound');
  });

  test(
    'resolveItem stores the ask-once alias and import adds to pantry',
    () async {
      when(
        () => client.fetchQrUrl(any()),
      ).thenAnswer((_) async => fixtureXml());
      final db = await helper.database;
      // Pre-cache the cEAN product so item 1 resolves by barcode.
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: '7891234567890',
          name: 'Arroz 5kg',
          source: 'api',
        ),
      );
      await service.fetchAndStore(db, qrRaw: qrUrl, online: true);
      var items = await const ReceiptDao().items(db, chave);
      final unresolved = items.singleWhere((i) => i.needsReview);

      // Identify the banana as a manual product.
      await const ProductDao().upsert(
        db,
        const Product(
          barcode: 'manual-banana',
          name: 'Banana prata',
          source: 'manual',
        ),
      );
      await service.resolveItem(db, unresolved.id!, 'manual-banana');
      items = await const ReceiptDao().items(db, chave);
      expect(items.singleWhere((i) => i.cprod == '2002').needsReview, isFalse);
      // Alias stored: same store+cprod resolves without asking again.
      expect(
        (await const AliasDao().find(
          db,
          storeCnpj: '12345678000195',
          cprod: '2002',
          description: 'banana prata kg',
        ))!.barcode,
        'manual-banana',
      );

      // Import into pantry 1 (seeded by default inventories).
      final imported = await service.importToInventory(db, chave, 1);
      expect(imported, 2); // both resolved items import (barcode + alias)
      final receipt = await const ReceiptDao().getReceipt(db, chave);
      expect(receipt?.status, 'imported');
      expect(receipt?.inventoryId, 1);

      final rows = await db.query(
        'inventory',
        where: 'inventory_id = 1 AND barcode = ?',
        whereArgs: ['manual-banana'],
      );
      expect(rows, hasLength(1));
      expect((rows.first['last_unit_price']! as num).toDouble(), 7.99);
      expect(rows.first['purchase_store'], 'Super Exemplo');

      // Undo removes the inventory row and marks the receipt fetched again.
      await service.undoImport(db, chave);
      final after = await db.query(
        'inventory',
        where: 'inventory_id = 1 AND barcode = ?',
        whereArgs: ['manual-banana'],
      );
      expect(after, isEmpty);
      expect(
        (await const ReceiptDao().getReceipt(db, chave))?.status,
        'fetched',
      );
    },
  );

  test('rejects non-NFC-e QR input', () async {
    final db = await helper.database;
    expect(
      () => service.fetchAndStore(
        db,
        qrRaw: 'https://pix.example/cob',
        online: true,
      ),
      throwsArgumentError,
    );
  });
}
