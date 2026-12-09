/// CRUD for the stores table with case-insensitive name upsert.
library;

import 'package:pantry_app/models/store.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the stores table.
class StoreDao {
  /// Creates the DAO.
  const StoreDao();

  /// Inserts a store or returns the existing one when the name matches
  /// case-insensitively. Always returns the store with its id.
  Future<Store> upsertByName(
    DatabaseExecutor db,
    String name, {
    String? cnpj,
  }) async {
    final trimmed = name.trim();
    final existing = await db.query(
      'stores',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [trimmed],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final store = Store.fromMap(existing.first);
      // Fill in the CNPJ when we learn it later (for example from a receipt).
      if (cnpj != null && store.cnpj == null) {
        await db.update(
          'stores',
          {'cnpj': cnpj},
          where: 'id = ?',
          whereArgs: [store.id],
        );
        return store.copyWith(cnpj: cnpj);
      }
      return store;
    }
    final id = await db.insert('stores', {'name': trimmed, 'cnpj': cnpj});
    return Store(id: id, name: trimmed, cnpj: cnpj);
  }

  /// Lists all stores ordered by name.
  Future<List<Store>> listAll(DatabaseExecutor db) async {
    final rows = await db.query('stores', orderBy: 'name COLLATE NOCASE');
    return rows.map(Store.fromMap).toList();
  }

  /// Returns the store with [id], or null.
  Future<Store?> getById(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'stores',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Store.fromMap(rows.first);
  }
}
