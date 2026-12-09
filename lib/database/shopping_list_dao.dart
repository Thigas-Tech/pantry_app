/// CRUD for the shopping_list table with explicit sort order.
library;

import 'package:pantry_app/models/shopping_item.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the shopping_list table.
class ShoppingListDao {
  /// Creates the DAO.
  const ShoppingListDao();

  /// Adds an item to the shopping list of pantry inventoryId.
  Future<int> add(DatabaseExecutor db, ShoppingItem item) async {
    final maxOrder = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) FROM shopping_list '
        'WHERE inventory_id = ?',
        [item.inventoryId],
      ),
    )!;
    return db.insert('shopping_list', {
      ...item.toMap()..remove('id'),
      'sort_order': maxOrder + 1,
    });
  }

  /// Updates an existing shopping item.
  Future<void> update(DatabaseExecutor db, ShoppingItem item) async {
    await db.update(
      'shopping_list',
      item.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Deletes the shopping item with [id].
  Future<void> delete(DatabaseExecutor db, int id) async {
    await db.delete('shopping_list', where: 'id = ?', whereArgs: [id]);
  }

  /// Marks the item with [id] as purchased (or not).
  Future<void> setPurchased(
    DatabaseExecutor db,
    int id, {
    required bool purchased,
  }) async {
    await db.update(
      'shopping_list',
      {'purchased': purchased ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Returns all shopping items of pantry inventoryId, unpurchased first
  /// then by sort order.
  Future<List<ShoppingItem>> listByInventory(
    DatabaseExecutor db,
    int inventoryId,
  ) async {
    final rows = await db.query(
      'shopping_list',
      where: 'inventory_id = ?',
      whereArgs: [inventoryId],
      orderBy: 'purchased, sort_order, id',
    );
    return rows.map(ShoppingItem.fromMap).toList();
  }

  /// Returns the number of unpurchased items in pantry inventoryId.
  Future<int> countUnpurchased(DatabaseExecutor db, int inventoryId) async =>
      Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM shopping_list '
          'WHERE inventory_id = ? AND purchased = 0',
          [inventoryId],
        ),
      )!;

  /// Deletes all purchased items of pantry inventoryId.
  Future<void> clearPurchased(DatabaseExecutor db, int inventoryId) async {
    await db.delete(
      'shopping_list',
      where: 'inventory_id = ? AND purchased = 1',
      whereArgs: [inventoryId],
    );
  }
}
