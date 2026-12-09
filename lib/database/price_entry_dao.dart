/// CRUD and SQL aggregations for price_entries (latest per store, cheapest
/// store, monthly spending).
library;

import 'package:pantry_app/models/price_entry.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD and aggregations for the price_entries table.
class PriceEntryDao {
  /// Creates the DAO.
  const PriceEntryDao();

  /// Inserts a price entry and returns it with the assigned id.
  Future<PriceEntry> insert(DatabaseExecutor db, PriceEntry entry) async {
    final id = await db.insert('price_entries', entry.toMap());
    return PriceEntry(
      id: id,
      barcode: entry.barcode,
      storeId: entry.storeId,
      storeName: entry.storeName,
      price: entry.price,
      purchasedAt: entry.purchasedAt,
      currency: entry.currency,
      quantity: entry.quantity,
      unit: entry.unit,
      discount: entry.discount,
      receiptImagePath: entry.receiptImagePath,
      inventoryId: entry.inventoryId,
      syncStatus: entry.syncStatus,
      remoteId: entry.remoteId,
    );
  }

  /// Returns all price entries for [barcode], newest first.
  Future<List<PriceEntry>> listForBarcode(
    DatabaseExecutor db,
    String barcode,
  ) async {
    final rows = await db.query(
      'price_entries',
      where: 'barcode = ?',
      whereArgs: [barcode],
      orderBy: 'purchased_at DESC, id DESC',
    );
    return rows.map(PriceEntry.fromMap).toList();
  }

  /// Returns the most recent entry per store for [barcode].
  Future<List<PriceEntry>> latestPerStore(
    DatabaseExecutor db,
    String barcode,
  ) async {
    final rows = await db.rawQuery(
      'SELECT p.* FROM price_entries p '
      'JOIN (SELECT store_id, MAX(purchased_at) AS mx FROM price_entries '
      'WHERE barcode = ? GROUP BY store_id) latest '
      'ON p.store_id = latest.store_id AND p.purchased_at = latest.mx '
      'WHERE p.barcode = ? ORDER BY p.price ASC',
      [barcode, barcode],
    );
    return rows.map(PriceEntry.fromMap).toList();
  }

  /// Returns the store with the cheapest latest price-per-unit for
  /// [barcode], or null when no entry has a known package quantity.
  Future<PriceEntry?> cheapestStore(DatabaseExecutor db, String barcode) async {
    final rows = await db.rawQuery(
      'SELECT * FROM price_entries WHERE barcode = ? '
      'AND quantity IS NOT NULL AND quantity > 0 '
      'ORDER BY price / quantity ASC, purchased_at DESC LIMIT 1',
      [barcode],
    );
    if (rows.isEmpty) return null;
    return PriceEntry.fromMap(rows.first);
  }

  /// Monthly spending in [currency]: list of (year-month, total) ordered
  /// chronologically. Only entries without a discount are summed as-is;
  /// discounted entries contribute price - discount.
  Future<List<Map<String, Object?>>> monthlySpending(
    DatabaseExecutor db, {
    String currency = 'BRL',
  }) async {
    final rows = await db.rawQuery(
      "SELECT strftime('%Y-%m', purchased_at / 1000, 'unixepoch') AS ym, "
      'SUM(price - COALESCE(discount, 0)) AS total '
      'FROM price_entries WHERE currency = ? '
      'GROUP BY ym ORDER BY ym ASC',
      [currency],
    );
    return rows;
  }

  /// Deletes entries older than [olderThanMillis] that are already synced
  /// or failed (pending/local_only entries are preserved for the outbox).
  Future<int> deleteStaleSynced(DatabaseExecutor db, int olderThanMillis) =>
      db.delete(
        'price_entries',
        where: 'purchased_at < ? AND sync_status != ?',
        whereArgs: [olderThanMillis, 'pending'],
      );
}
