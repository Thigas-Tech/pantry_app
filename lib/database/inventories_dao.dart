/// CRUD for the inventories (pantries) table, including seeding the default
/// 'Home' pantry.
library;

import 'package:pantry_app/models/pantry.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the inventories table (named pantries).
class InventoriesDao {
  /// Creates the DAO.
  const InventoriesDao();

  /// Seeds the default 'Home' pantry when the table is empty.
  Future<void> seedDefault(DatabaseExecutor db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM inventories'),
    )!;
    if (count == 0) {
      await db.insert('inventories', {
        'name': 'Home',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  /// Returns all pantries ordered by creation.
  Future<List<Pantry>> listAll(DatabaseExecutor db) async {
    final rows = await db.query('inventories', orderBy: 'created_at, id');
    return rows.map(Pantry.fromMap).toList();
  }

  /// Returns the pantry with [id], or null when it does not exist.
  Future<Pantry?> getById(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'inventories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Pantry.fromMap(rows.first);
  }

  /// Creates a pantry and returns its id.
  Future<int> create(DatabaseExecutor db, String name) async => db.insert(
    'inventories',
    {'name': name, 'created_at': DateTime.now().millisecondsSinceEpoch},
  );

  /// Renames a pantry.
  Future<void> rename(DatabaseExecutor db, int id, String name) async {
    await db.update(
      'inventories',
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes a pantry and all of its inventory and shopping list rows.
  Future<void> delete(DatabaseExecutor db, int id) async {
    await db.delete('inventory', where: 'inventory_id = ?', whereArgs: [id]);
    await db.delete(
      'shopping_list',
      where: 'inventory_id = ?',
      whereArgs: [id],
    );
    await db.delete('inventories', where: 'id = ?', whereArgs: [id]);
  }
}
