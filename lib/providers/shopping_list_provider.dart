/// Riverpod providers for the shopping list of the active pantry and its
/// mutations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/shopping_list_dao.dart';
import 'package:pantry_app/models/shopping_item.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';

/// Provides the [ShoppingListDao].
final shoppingListDaoProvider = Provider<ShoppingListDao>(
  (ref) => const ShoppingListDao(),
);

/// Lists the shopping items of the active pantry.
/// Invalidate after every mutation.
final shoppingListProvider = FutureProvider<List<ShoppingItem>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final inventoryId = ref.watch(activeInventoryProvider);
  return ref.watch(shoppingListDaoProvider).listByInventory(db, inventoryId);
});

/// Number of unpurchased items of the active pantry (for the nav badge).
final shoppingBadgeProvider = FutureProvider<int>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final inventoryId = ref.watch(activeInventoryProvider);
  return ref.watch(shoppingListDaoProvider).countUnpurchased(db, inventoryId);
});

/// Adds a free-text item to the shopping list of the active pantry.
Future<void> addShoppingItem(WidgetRef ref, String label) async {
  final db = await ref.read(databaseProvider.future);
  final inventoryId = ref.read(activeInventoryProvider);
  await ref
      .read(shoppingListDaoProvider)
      .add(db, ShoppingItem(id: 0, inventoryId: inventoryId, label: label));
  ref
    ..invalidate(shoppingListProvider)
    ..invalidate(shoppingBadgeProvider);
}

/// Toggles the purchased flag of an item.
Future<void> togglePurchased(WidgetRef ref, ShoppingItem item) async {
  final db = await ref.read(databaseProvider.future);
  await ref
      .read(shoppingListDaoProvider)
      .setPurchased(db, item.id, purchased: !item.purchased);
  ref
    ..invalidate(shoppingListProvider)
    ..invalidate(shoppingBadgeProvider);
}

/// Deletes a shopping item.
Future<void> deleteShoppingItem(WidgetRef ref, int id) async {
  final db = await ref.read(databaseProvider.future);
  await ref.read(shoppingListDaoProvider).delete(db, id);
  ref
    ..invalidate(shoppingListProvider)
    ..invalidate(shoppingBadgeProvider);
}

/// Removes all purchased items of the active pantry.
Future<void> clearPurchased(WidgetRef ref) async {
  final db = await ref.read(databaseProvider.future);
  final inventoryId = ref.read(activeInventoryProvider);
  await ref.read(shoppingListDaoProvider).clearPurchased(db, inventoryId);
  ref
    ..invalidate(shoppingListProvider)
    ..invalidate(shoppingBadgeProvider);
}
