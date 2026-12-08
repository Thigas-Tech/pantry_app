import 'package:pantry_app/models/product.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the products table (the local product cache).
class ProductDao {
  /// Creates the DAO.
  const ProductDao();

  /// Inserts or replaces a product in the cache.
  Future<void> upsert(DatabaseExecutor db, Product product) async {
    await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Returns the cached product for [barcode], or null when unknown.
  Future<Product?> getByBarcode(DatabaseExecutor db, String barcode) async {
    final rows = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  /// Returns cached products whose name or brand matches [query]
  /// (case-insensitive substring), ordered by name.
  Future<List<Product>> search(DatabaseExecutor db, String query) async {
    final like = '%${query.toLowerCase()}%';
    final rows = await db.query(
      'products',
      where: "LOWER(name) LIKE ? OR LOWER(COALESCE(brand, '')) LIKE ?",
      whereArgs: [like, like],
      orderBy: 'name COLLATE NOCASE',
      limit: 50,
    );
    return rows.map(Product.fromMap).toList();
  }

  /// Deletes a product from the cache.
  Future<void> delete(DatabaseExecutor db, String barcode) async {
    await db.delete('products', where: 'barcode = ?', whereArgs: [barcode]);
  }

  /// Deletes cached API products that are not referenced by any inventory
  /// row and are older than [olderThanMillis]. Manual products are kept.
  Future<int> pruneStaleCache(DatabaseExecutor db, int olderThanMillis) async =>
      db.delete(
        'products',
        where:
            "source = 'api' AND (last_synced IS NULL OR last_synced < ?) "
            'AND NOT EXISTS ( '
            'SELECT 1 FROM inventory i WHERE i.barcode = products.barcode)',
        whereArgs: [olderThanMillis],
      );
}
