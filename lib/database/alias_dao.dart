/// CRUD for the product_aliases table (ask-once mapping of receipt items to
/// products).
library;

import 'package:pantry_app/models/product_alias.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD for the `product_aliases` table (ask-once mapping of receipt items to
/// app products, keyed by store CNPJ + `cProd` + normalized description).
class AliasDao {
  /// Creates the DAO.
  const AliasDao();

  /// Finds the alias for a store item, or null when never identified.
  ///
  /// [description] is normalized with [ProductAlias.normalizeDescription], so
  /// capitalization, accents and spacing do not matter.
  Future<ProductAlias?> find(
    DatabaseExecutor db, {
    required String storeCnpj,
    required String cprod,
    required String description,
  }) async {
    final rows = await db.query(
      'product_aliases',
      where: 'store_cnpj = ? AND cprod = ? AND description_norm = ?',
      whereArgs: [
        storeCnpj,
        cprod,
        ProductAlias.normalizeDescription(description),
      ],
    );
    return rows.isEmpty ? null : ProductAlias.fromMap(rows.first);
  }

  /// Creates or replaces the alias (stores may reuse a `cProd` over time, so
  /// the newest identification wins).
  Future<void> upsert(
    DatabaseExecutor db, {
    required String storeCnpj,
    required String cprod,
    required String description,
    required String barcode,
  }) async {
    await db.insert(
      'product_aliases',
      ProductAlias(
        storeCnpj: storeCnpj,
        cprod: cprod,
        descriptionNorm: ProductAlias.normalizeDescription(description),
        barcode: barcode,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
