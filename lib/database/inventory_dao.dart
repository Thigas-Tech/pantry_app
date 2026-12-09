/// CRUD for inventory items, including the join with products used by the home
/// list.
library;

import 'package:pantry_app/models/inventory_entry.dart';
import 'package:pantry_app/models/inventory_item.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the inventory table, including the join with
/// products used by the home screen.
class InventoryDao {
  /// Creates the DAO.
  const InventoryDao();

  static const String _joinSelect = '''
    i.id, i.barcode, i.inventory_id, i.quantity, i.unit, i.expiry_date,
    i.location, i.notes, i.date_added,
    p.name AS product_name, p.brand, p.image_url, p.category,
    p.quantity AS quantity_label, p.ingredients, p.serving_size,
    p.energy_kcal, p.protein_g, p.carbs_g, p.fat_g, p.fiber_g, p.salt_g,
    p.nutriscore_grade, p.source, p.last_synced
  ''';

  /// Adds [item] to a pantry and returns the new row id.
  Future<int> add(DatabaseExecutor db, InventoryItem item) async =>
      db.insert('inventory', {
        'barcode': item.barcode,
        'inventory_id': item.inventoryId,
        'quantity': item.quantity,
        'unit': item.unit,
        'expiry_date': item.expiryDate,
        'location': item.location,
        'notes': item.notes,
        'date_added': item.dateAdded ?? DateTime.now().millisecondsSinceEpoch,
      });

  /// Updates an existing item.
  Future<void> update(DatabaseExecutor db, InventoryItem item) async {
    await db.update(
      'inventory',
      item.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Deletes the item with [id].
  Future<void> delete(DatabaseExecutor db, int id) async {
    await db.delete('inventory', where: 'id = ?', whereArgs: [id]);
  }

  /// Returns the item with [id], or null when it does not exist.
  Future<InventoryItem?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'inventory',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return InventoryItem.fromMap(rows.first);
  }

  /// Deletes the item with [id] and returns it, for undo support.
  Future<InventoryItem?> deleteAndReturn(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'inventory',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final item = InventoryItem.fromMap(rows.first);
    await delete(db, id);
    return item;
  }

  /// Returns all items of pantry inventoryId joined with their products,
  /// ordered by expiry date (nulls last) then date added.
  Future<List<InventoryEntry>> listByInventory(
    DatabaseExecutor db,
    int inventoryId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT $_joinSelect
      FROM inventory i
      JOIN products p ON p.barcode = i.barcode
      WHERE i.inventory_id = ?
      ORDER BY i.expiry_date IS NULL, i.expiry_date, i.date_added DESC
    ''',
      [inventoryId],
    );
    return rows.map(InventoryEntry.fromMap).toList();
  }

  /// Returns the item with [id] joined with its product, or null.
  Future<InventoryEntry?> getEntryById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
      SELECT $_joinSelect
      FROM inventory i
      JOIN products p ON p.barcode = i.barcode
      WHERE i.id = ?
      LIMIT 1
    ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return InventoryEntry.fromMap(rows.first);
  }

  /// Returns the first item stored for [barcode] in pantry inventoryId,
  /// or null when the product is not in that pantry.
  Future<InventoryItem?> findByBarcode(
    DatabaseExecutor db,
    String barcode,
    int inventoryId,
  ) async {
    final rows = await db.query(
      'inventory',
      where: 'barcode = ? AND inventory_id = ?',
      whereArgs: [barcode, inventoryId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return InventoryItem.fromMap(rows.first);
  }

  /// Counts the items in pantry inventoryId.
  Future<int> countByInventory(DatabaseExecutor db, int inventoryId) async =>
      Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM inventory WHERE inventory_id = ?',
          [inventoryId],
        ),
      )!;
}
