/// Offline-first product cache: local SQLite (protobuf payload + ETag) first,
/// OFF API fetch when missing or stale; manual products are never overwritten
/// by API data.
library;

import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/services/off_api_client.dart';
import 'package:pantry_app/utils/logger.dart';

/// Offline-first product cache backed by SQLite and the Open Food Facts API.
///
/// Lookups hit the local cache first; when the product is unknown (or stale)
/// and the device is online, it is fetched from OFF and cached. Manual
/// products are never overwritten by API data.
class ProductRepository {
  /// Creates the repository.
  ProductRepository({
    required DatabaseHelper databaseHelper,
    required OffApiClient offApiClient,
    int? staleAfterMillis,
  }) : _db = databaseHelper,
       _off = offApiClient,
       _productDao = const ProductDao(),
       staleAfterMillis =
           staleAfterMillis ?? const Duration(days: 60).inMilliseconds;

  /// Products older than this are re-fetched from OFF when online.
  static final int twoMonthsMillis = const Duration(days: 60).inMilliseconds;

  final DatabaseHelper _db;
  final OffApiClient _off;
  final ProductDao _productDao;

  /// How old a cached API product may be before it is considered stale.
  final int staleAfterMillis;

  /// Returns the product for [barcode], using the cache when fresh and
  /// fetching from OFF when missing or stale and [online] is true.
  Future<Product?> getProduct(String barcode, {bool online = true}) async {
    final db = await _db.database;
    final cached = await _productDao.getByBarcode(db, barcode);
    final now = DateTime.now().millisecondsSinceEpoch;
    final fresh =
        cached != null &&
        (cached.source == 'manual' ||
            (cached.lastSynced != null &&
                now - cached.lastSynced! < staleAfterMillis));
    if (fresh) {
      logInfo('Product cache hit for $barcode');
      return cached;
    }
    if (!online) {
      logInfo('Offline: returning cached product for $barcode (may be stale)');
      return cached;
    }
    logInfo('Fetching product $barcode from Open Food Facts');
    final result = await _off.fetchProduct(barcode, etag: cached?.etag);
    if (result.notModified) {
      // Cache is still fresh per the server; just bump last_synced.
      final refreshed = cached!.copyWith(
        lastSynced: DateTime.now().millisecondsSinceEpoch,
        etag: result.etag ?? cached.etag,
      );
      await _productDao.upsert(db, refreshed);
      return refreshed;
    }
    if (result.product case final remote?) {
      await _productDao.upsert(
        db,
        remote.copyWith(etag: result.etag ?? remote.etag),
      );
      return remote.copyWith(etag: result.etag ?? remote.etag);
    }
    return cached;
  }

  /// Searches the local cache by [query].
  Future<List<Product>> searchCache(String query) async {
    final db = await _db.database;
    return _productDao.search(db, query);
  }

  /// Searches OFF by [query] (requires connectivity).
  Future<List<Product>> searchRemote(String query) async =>
      _off.searchProducts(query);

  /// Saves a product in the cache (manual entry or OFF refresh).
  Future<void> saveProduct(Product product) async {
    final db = await _db.database;
    await _productDao.upsert(db, product);
  }

  /// Removes cached API products that are stale and not in any pantry.
  Future<void> pruneStaleCache() async {
    final db = await _db.database;
    final cutoff = DateTime.now().millisecondsSinceEpoch - twoMonthsMillis;
    final removed = await _productDao.pruneStaleCache(db, cutoff);
    if (removed > 0) logInfo('Pruned $removed stale cached products');
  }
}
