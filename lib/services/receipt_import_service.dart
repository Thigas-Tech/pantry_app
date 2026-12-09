/// Idempotent NFC-e import: fetch (with a pending_fetch offline outbox), parse,
/// ask-once alias resolution (cEAN cache first, then the per-store alias), and
/// add the items to a pantry with last price/store; undo supported.
library;

import 'package:pantry_app/database/alias_dao.dart';
import 'package:pantry_app/database/inventory_dao.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/database/receipt_dao.dart';
import 'package:pantry_app/models/inventory_item.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/models/receipt.dart';
import 'package:pantry_app/models/receipt_item.dart';
import 'package:pantry_app/services/nfce_client.dart';
import 'package:pantry_app/services/nfce_parser.dart';
import 'package:pantry_app/services/nfce_qr_parser.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:sqflite/sqflite.dart';

/// Orchestrates the NFC-e receipt flow: QR → fetch → parse → alias resolution
/// → review → import into a pantry (with last paid price + store).
///
/// Privacy: the full QR URL is used transiently for the fetch and is never
/// persisted or logged; only the 44-digit key is stored (the URL can carry
/// the consumer's CPF in `cDest`/`idDest`). Receipt products are created with
/// `source: 'manual'` and a synthetic `manual-` barcode (AGENTS.md rule 3).
class ReceiptImportService {
  /// Creates the service with injectable dependencies for tests.
  ReceiptImportService({NfceClient? client})
    : _client = client ?? NfceClient(),
      _receiptDao = const ReceiptDao(),
      _aliasDao = const AliasDao(),
      _productDao = const ProductDao(),
      _inventoryDao = const InventoryDao();

  final NfceClient _client;
  final ReceiptDao _receiptDao;
  final AliasDao _aliasDao;
  final ProductDao _productDao;
  final InventoryDao _inventoryDao;

  /// Fetches (or reuses) the receipt for a scanned QR [qrRaw] and stores its
  /// items with automatic resolution (cEAN cache hit first, then alias).
  ///
  /// Idempotent: the access key is the primary key. When offline or the
  /// fetch fails transiently, the receipt is stored as `pending_fetch` and
  /// can be retried with [flushPending].
  Future<Receipt> fetchAndStore(
    Database db, {
    required String qrRaw,
    required bool online,
  }) async {
    final qr = parseNfceQrCode(qrRaw);
    if (qr == null) {
      throw ArgumentError('Not an NFC-e QR Code URL');
    }
    final existing = await _receiptDao.getReceipt(db, qr.chave);
    if (existing != null) return existing;

    if (!online) {
      return _storePending(db, qr, 'offline');
    }
    try {
      final body = await _client.fetchQrUrl(qr.qrUrl);
      final parsed = body.trimLeft().startsWith('<')
          ? parseNfceXml(body)
          : parseDanfeHtml(body);
      final now = DateTime.now().millisecondsSinceEpoch;
      final receipt = Receipt(
        chaveAcesso: qr.chave,
        uf: qr.uf,
        storeCnpj: parsed.storeCnpj,
        storeName: parsed.storeName,
        emittedAt: parsed.emittedAtMillis,
        total: parsed.total,
        status: parsed.authorized ? 'fetched' : 'error',
        rawSource: 'qr',
        errorMessage: parsed.authorized ? null : 'not_authorized',
        fetchedAt: now,
      );
      await _receiptDao.upsertReceipt(db, receipt);
      final storeCnpj = parsed.storeCnpj ?? '';
      final items = <ReceiptItem>[];
      for (final p in parsed.items) {
        final resolved = await _resolveBarcode(db, p, storeCnpj);
        items.add(
          ReceiptItem(
            chaveAcesso: qr.chave,
            cprod: p.cprod,
            cean: p.cean,
            description: p.description,
            quantity: p.quantity,
            unit: p.unit,
            unitPrice: p.unitPrice,
            totalPrice: p.totalPrice,
            resolvedBarcode: resolved,
            needsReview: resolved == null,
          ),
        );
      }
      await _receiptDao.replaceItems(db, qr.chave, items);
      logInfo(
        'NFC-e fetched: uf=${qr.uf} items=${items.length} '
        'pending=${items.where((i) => i.needsReview).length}',
        tag: 'nfce',
      );
      return receipt;
    } on NfceFetchException catch (e) {
      final status = e.kind == NfceFetchError.notFound
          ? 'error'
          : 'pending_fetch';
      return _storePending(db, qr, e.kind.name, status: status);
    } on FormatException catch (e) {
      logWarning('NFC-e parse failed', tag: 'nfce', error: e);
      return _storePending(db, qr, 'parse_failed');
    }
  }

  Future<Receipt> _storePending(
    Database db,
    NfceQrData qr,
    String reason, {
    String status = 'pending_fetch',
  }) async {
    final receipt = Receipt(
      chaveAcesso: qr.chave,
      uf: qr.uf,
      status: status,
      rawSource: 'qr',
      errorMessage: reason,
      fetchedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _receiptDao.upsertReceipt(db, receipt);
    return receipt;
  }

  /// Resolves an item to an app barcode: cEAN cache hit first (a real GTIN),
  /// then the store alias. 'SEM GTIN' is never treated as a barcode.
  Future<String?> _resolveBarcode(
    Database db,
    ParsedReceiptItem item,
    String storeCnpj,
  ) async {
    final cean = item.cean;
    if (cean != null && cean != 'SEM GTIN' && cean.isNotEmpty) {
      final cached = await _productDao.getByBarcode(db, cean);
      if (cached != null) return cean;
    }
    final alias = await _aliasDao.find(
      db,
      storeCnpj: storeCnpj,
      cprod: item.cprod,
      description: item.description,
    );
    return alias?.barcode;
  }

  /// Marks item [itemId] as [barcode] and stores the ask-once alias.
  Future<void> resolveItem(Database db, int itemId, String barcode) async {
    final rows = await db.query(
      'receipt_items',
      where: 'id = ?',
      whereArgs: [itemId],
    );
    if (rows.isEmpty) return;
    final item = ReceiptItem.fromMap(rows.first);
    final receipt = await _receiptDao.getReceipt(db, item.chaveAcesso);
    await _receiptDao.resolveItem(db, itemId, barcode: barcode);
    if (receipt?.storeCnpj != null) {
      await _aliasDao.upsert(
        db,
        storeCnpj: receipt!.storeCnpj!,
        cprod: item.cprod,
        description: item.description,
        barcode: barcode,
      );
    }
    logInfo('NFC-e item resolved (alias stored)', tag: 'nfce');
  }

  /// Retries all `pending_fetch` receipts using the chave-only consulta URL.
  /// Returns how many were fetched.
  Future<int> flushPending(Database db) async {
    final pending = await _receiptDao.receiptsByStatus(db, 'pending_fetch');
    var fetched = 0;
    for (final receipt in pending) {
      try {
        final body = await _client.fetchByChave(receipt.chaveAcesso);
        final parsed = body.trimLeft().startsWith('<')
            ? parseNfceXml(body)
            : parseDanfeHtml(body);
        await _receiptDao.upsertReceipt(
          db,
          receipt.copyWith(
            status: 'fetched',
            storeCnpj: parsed.storeCnpj,
            storeName: parsed.storeName,
            emittedAt: parsed.emittedAtMillis,
            total: parsed.total,
            fetchedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
        final storeCnpj = parsed.storeCnpj ?? '';
        final items = <ReceiptItem>[];
        for (final p in parsed.items) {
          final resolved = await _resolveBarcode(db, p, storeCnpj);
          items.add(
            ReceiptItem(
              chaveAcesso: receipt.chaveAcesso,
              cprod: p.cprod,
              cean: p.cean,
              description: p.description,
              quantity: p.quantity,
              unit: p.unit,
              unitPrice: p.unitPrice,
              totalPrice: p.totalPrice,
              resolvedBarcode: resolved,
              needsReview: resolved == null,
            ),
          );
        }
        await _receiptDao.replaceItems(db, receipt.chaveAcesso, items);
        fetched++;
      } on NfceFetchException catch (e) {
        await _receiptDao.upsertReceipt(
          db,
          receipt.copyWith(
            status: e.kind == NfceFetchError.notFound
                ? 'error'
                : 'pending_fetch',
            errorMessage: e.kind.name,
          ),
        );
      } on FormatException {
        await _receiptDao.upsertReceipt(
          db,
          receipt.copyWith(errorMessage: 'parse_failed'),
        );
      }
    }
    return fetched;
  }

  /// Imports all resolved items of [chaveAcesso] into [inventoryId], summing
  /// quantities when the product is already there, and records the last paid
  /// unit price + store on the inventory row. Returns the number of items
  /// imported.
  Future<int> importToInventory(
    Database db,
    String chaveAcesso,
    int inventoryId,
  ) async {
    final receipt = await _receiptDao.getReceipt(db, chaveAcesso);
    if (receipt == null) return 0;
    final items = await _receiptDao.items(db, chaveAcesso);
    var imported = 0;
    await db.transaction((txn) async {
      for (final item in items) {
        final resolved = item.resolvedBarcode;
        if (resolved == null || item.needsReview) continue;
        final barcode = await _ensureProduct(txn, item, resolved);
        final existing = await _inventoryDao.findByBarcode(
          txn,
          barcode,
          inventoryId,
        );
        int rowId;
        if (existing != null) {
          rowId = existing.id;
          await txn.update(
            'inventory',
            {
              'quantity': existing.quantity + item.quantity,
              'last_unit_price': item.unitPrice,
              'purchase_store': receipt.storeName ?? receipt.storeCnpj,
            },
            where: 'id = ?',
            whereArgs: [rowId],
          );
        } else {
          rowId = await _inventoryDao.add(
            txn,
            InventoryItem(
              id: 0,
              barcode: barcode,
              inventoryId: inventoryId,
              quantity: item.quantity,
              unit: item.unit ?? 'pieces',
            ),
          );
          await txn.update(
            'inventory',
            {
              'last_unit_price': item.unitPrice,
              'purchase_store': receipt.storeName ?? receipt.storeCnpj,
            },
            where: 'id = ?',
            whereArgs: [rowId],
          );
        }
        if (item.id != null) {
          await _receiptDao.linkInventoryItem(txn, item.id!, rowId);
        }
        imported++;
      }
      await _receiptDao.upsertReceipt(
        txn,
        receipt.copyWith(status: 'imported', inventoryId: inventoryId),
      );
    });
    logInfo(
      'NFC-e imported: $imported items into pantry $inventoryId',
      tag: 'nfce',
    );
    return imported;
  }

  /// Undoes an import: subtracts the imported quantities from the linked
  /// inventory rows (deleting rows that reach zero, i.e. rows the import
  /// created) and marks the receipt as `fetched` again. Pre-existing pantry
  /// items keep their previous quantity.
  Future<void> undoImport(Database db, String chaveAcesso) async {
    final receipt = await _receiptDao.getReceipt(db, chaveAcesso);
    if (receipt == null) return;
    final items = await _receiptDao.items(db, chaveAcesso);
    await db.transaction((txn) async {
      // Unlink first so the inventory DELETE below does not trip the FK.
      await _receiptDao.unlinkImportedItems(txn, chaveAcesso);
      for (final item in items) {
        final rowId = item.inventoryItemId;
        if (rowId == null) continue;
        final row = await _inventoryDao.findById(txn, rowId);
        if (row == null) continue;
        final remaining = row.quantity - item.quantity;
        if (remaining <= 0.000001) {
          await _inventoryDao.delete(txn, rowId);
        } else {
          await _inventoryDao.update(txn, row.copyWith(quantity: remaining));
        }
      }
      await _receiptDao.upsertReceipt(txn, receipt.copyWith(status: 'fetched'));
    });
  }

  /// Returns the effective barcode, creating a `manual-` product when the
  /// resolved barcode does not exist yet (store-only products).
  Future<String> _ensureProduct(
    DatabaseExecutor db,
    ReceiptItem item,
    String barcode,
  ) async {
    final existing = await _productDao.getByBarcode(db, barcode);
    if (existing != null) return barcode;
    // Synthetic barcode for store-only products (never collides with real
    // EANs) and manual source per AGENTS.md rule 3.
    final synthetic =
        'manual-${item.chaveAcesso.substring(0, 8)}-${item.cprod}';
    await _productDao.upsert(
      db,
      Product(
        barcode: synthetic,
        name: item.description,
        source: 'manual',
        lastSynced: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (item.id != null) {
      await _receiptDao.resolveItem(db, item.id!, barcode: synthetic);
    }
    return synthetic;
  }
}
