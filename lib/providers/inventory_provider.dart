/// Riverpod providers for the active pantry's inventory: joined item+product
/// entries grouped by expiry status, plus add/update/remove mutations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/inventory_dao.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/models/inventory_entry.dart';
import 'package:pantry_app/models/inventory_item.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';

/// Provides the [InventoryDao].
final inventoryDaoProvider = Provider<InventoryDao>(
  (ref) => const InventoryDao(),
);

/// Provides the [ProductDao].
final productDaoProvider = Provider<ProductDao>((ref) => const ProductDao());

/// Lists the joined inventory entries of the active pantry.
/// Invalidate after every mutation.
final inventoryListProvider = FutureProvider<List<InventoryEntry>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final inventoryId = ref.watch(activeInventoryProvider);
  return ref.watch(inventoryDaoProvider).listByInventory(db, inventoryId);
});

/// Adds [item] to the active pantry.
Future<int> addInventoryItem(WidgetRef ref, InventoryItem item) async {
  final db = await ref.read(databaseProvider.future);
  final id = await ref.read(inventoryDaoProvider).add(db, item);
  ref.invalidate(inventoryListProvider);
  return id;
}

/// Updates an item and reloads the list.
Future<void> updateInventoryItem(WidgetRef ref, InventoryItem item) async {
  final db = await ref.read(databaseProvider.future);
  await ref.read(inventoryDaoProvider).update(db, item);
  ref.invalidate(inventoryListProvider);
}

/// Deletes an item, returning it so the caller can offer undo.
Future<InventoryItem?> deleteInventoryItem(WidgetRef ref, int id) async {
  final db = await ref.read(databaseProvider.future);
  final item = await ref.read(inventoryDaoProvider).deleteAndReturn(db, id);
  ref.invalidate(inventoryListProvider);
  return item;
}

/// Re-inserts a previously deleted item (undo).
Future<void> restoreInventoryItem(WidgetRef ref, InventoryItem item) async {
  final db = await ref.read(databaseProvider.future);
  await ref.read(inventoryDaoProvider).add(db, item);
  ref.invalidate(inventoryListProvider);
}
