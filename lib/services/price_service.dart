/// Records and queries per-store price history using the outbox model
/// (local_only -> pending -> synced) for the future gRPC backend; entries
/// survive product-cache pruning.
library;

import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/price_entry_dao.dart';
import 'package:pantry_app/database/store_dao.dart';
import 'package:pantry_app/models/price_entry.dart';
import 'package:pantry_app/models/store.dart';

/// Records and queries per-store price history.
///
/// Prices are stored locally first (outbox model: `sync_status` starts as
/// `local_only` and becomes `pending` when queued for the future gRPC
/// backend). Price entries never reference the product cache by foreign
/// key, so history survives cache pruning.
class PriceService {
  /// Creates the service.
  PriceService({required DatabaseHelper databaseHelper}) : _db = databaseHelper;

  final DatabaseHelper _db;
  final StoreDao _storeDao = const StoreDao();
  final PriceEntryDao _priceDao = const PriceEntryDao();

  /// Records a price for [barcode] at [storeName], creating the store when
  /// needed. Returns the stored entry with its id.
  Future<PriceEntry> recordPrice({
    required String barcode,
    required String storeName,
    required double price,
    required int purchasedAt,
    String? cnpj,
    double? quantity,
    String? unit,
    double? discount,
    int? inventoryId,
  }) async {
    final db = await _db.database;
    final store = await _storeDao.upsertByName(db, storeName, cnpj: cnpj);
    return _priceDao.insert(
      db,
      PriceEntry(
        barcode: barcode,
        storeId: store.id,
        storeName: store.name,
        price: price,
        purchasedAt: purchasedAt,
        quantity: quantity,
        unit: unit,
        discount: discount,
        inventoryId: inventoryId,
      ),
    );
  }

  /// Full price history for [barcode], newest first.
  Future<List<PriceEntry>> history(String barcode) async {
    final db = await _db.database;
    return _priceDao.listForBarcode(db, barcode);
  }

  /// Most recent price per store for [barcode], cheapest first.
  Future<List<PriceEntry>> latestPerStore(String barcode) async {
    final db = await _db.database;
    return _priceDao.latestPerStore(db, barcode);
  }

  /// The cheapest known price-per-unit for [barcode], or null.
  Future<PriceEntry?> cheapestStore(String barcode) async {
    final db = await _db.database;
    return _priceDao.cheapestStore(db, barcode);
  }

  /// Monthly spending totals (BRL), chronological.
  Future<List<Map<String, Object?>>> monthlySpending() async {
    final db = await _db.database;
    return _priceDao.monthlySpending(db);
  }

  /// Total spent per store name: list of (store_name, total).
  Future<List<Map<String, Object?>>> spendingPerStore() async {
    final db = await _db.database;
    return db.rawQuery(
      'SELECT store_name, SUM(price - COALESCE(discount, 0)) AS total '
      'FROM price_entries GROUP BY store_name ORDER BY total DESC',
    );
  }

  /// All known stores, alphabetically.
  Future<List<Store>> stores() async {
    final db = await _db.database;
    return _storeDao.listAll(db);
  }
}
