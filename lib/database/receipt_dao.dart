/// CRUD for the receipts and receipt_items tables, including the pending_fetch
/// outbox queries.
library;

import 'package:pantry_app/models/receipt.dart';
import 'package:pantry_app/models/receipt_item.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD for the `receipts` and `receipt_items` tables (NFC-e outbox/inbox).
class ReceiptDao {
  /// Creates the DAO.
  const ReceiptDao();

  /// Returns the receipt for [chaveAcesso], or null.
  Future<Receipt?> getReceipt(DatabaseExecutor db, String chaveAcesso) async {
    final rows = await db.query(
      'receipts',
      where: 'chave_acesso = ?',
      whereArgs: [chaveAcesso],
    );
    return rows.isEmpty ? null : Receipt.fromMap(rows.first);
  }

  /// Inserts a receipt row, or updates it when the key already exists.
  ///
  /// Never uses `ConflictAlgorithm.replace`: a REPLACE deletes the existing
  /// row, which would fire the `ON DELETE CASCADE` on `receipt_items` and
  /// wipe the stored items/links.
  Future<void> upsertReceipt(DatabaseExecutor db, Receipt receipt) async {
    final values = receipt.toMap()..remove('chave_acesso');
    final updated = await db.update(
      'receipts',
      values,
      where: 'chave_acesso = ?',
      whereArgs: [receipt.chaveAcesso],
    );
    if (updated == 0) {
      await db.insert('receipts', receipt.toMap());
    }
  }

  /// Lists receipts with [status] (e.g. 'pending_fetch'), oldest first.
  Future<List<Receipt>> receiptsByStatus(
    DatabaseExecutor db,
    String status,
  ) async {
    final rows = await db.query(
      'receipts',
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'fetched_at ASC, rowid ASC',
    );
    return rows.map(Receipt.fromMap).toList();
  }

  /// Deletes a receipt and (cascade) its items.
  Future<void> deleteReceipt(DatabaseExecutor db, String chaveAcesso) => db
      .delete('receipts', where: 'chave_acesso = ?', whereArgs: [chaveAcesso]);

  /// Replaces all items of a receipt (used right after a fetch).
  Future<void> replaceItems(
    DatabaseExecutor db,
    String chaveAcesso,
    List<ReceiptItem> items,
  ) async {
    await db.delete(
      'receipt_items',
      where: 'chave_acesso = ?',
      whereArgs: [chaveAcesso],
    );
    for (final item in items) {
      await db.insert('receipt_items', item.toMap());
    }
  }

  /// Lists the items of a receipt.
  Future<List<ReceiptItem>> items(
    DatabaseExecutor db,
    String chaveAcesso,
  ) async {
    final rows = await db.query(
      'receipt_items',
      where: 'chave_acesso = ?',
      whereArgs: [chaveAcesso],
      orderBy: 'id ASC',
    );
    return rows.map(ReceiptItem.fromMap).toList();
  }

  /// Updates the resolution of one item.
  Future<void> resolveItem(
    DatabaseExecutor db,
    int itemId, {
    required String barcode,
  }) => db.update(
    'receipt_items',
    {'resolved_barcode': barcode, 'needs_review': 0},
    where: 'id = ?',
    whereArgs: [itemId],
  );

  /// Links an item to the inventory row created on import.
  Future<void> linkInventoryItem(
    DatabaseExecutor db,
    int itemId,
    int inventoryItemId,
  ) => db.update(
    'receipt_items',
    {'inventory_item_id': inventoryItemId},
    where: 'id = ?',
    whereArgs: [itemId],
  );

  /// Unlinks all imported items of a receipt (undo) and returns their
  /// inventory row ids so the caller can delete them.
  Future<List<int>> unlinkImportedItems(
    DatabaseExecutor db,
    String chaveAcesso,
  ) async {
    final rows = await db.query(
      'receipt_items',
      columns: ['id', 'inventory_item_id'],
      where: 'chave_acesso = ? AND inventory_item_id IS NOT NULL',
      whereArgs: [chaveAcesso],
    );
    final ids = rows
        .map((r) => r['inventory_item_id']! as int)
        .toList(growable: false);
    await db.update(
      'receipt_items',
      {'inventory_item_id': null},
      where: 'chave_acesso = ?',
      whereArgs: [chaveAcesso],
    );
    return ids;
  }

  /// Deletes all fiscal data (receipts, items, aliases) — Settings action.
  Future<void> clearAllFiscalData(DatabaseExecutor db) async {
    await db.delete('receipt_items');
    await db.delete('receipts');
    await db.delete('product_aliases');
  }
}
