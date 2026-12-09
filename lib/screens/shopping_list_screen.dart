/// Shopping list tab of the active pantry: add, toggle, delete and move
/// purchased items into the pantry.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/inventory_item.dart';
import 'package:pantry_app/models/shopping_item.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/inventory_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/providers/shopping_list_provider.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// Shopping list of the active pantry, with add, toggle, delete and
/// move-purchased-to-pantry actions.
class ShoppingListScreen extends ConsumerStatefulWidget {
  /// Creates the shopping list screen.
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final itemsAsync = ref.watch(shoppingListProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingList),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: l10n.clearPurchased,
            onPressed: () => clearPurchased(ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: l10n.addItem,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: _add,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  onPressed: () => _add(_controller.text),
                ),
              ],
            ),
          ),
          Expanded(
            child: itemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) {
                if (items.isEmpty) {
                  return Center(child: Text(l10n.emptyShoppingList));
                }
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Theme.of(context).colorScheme.error,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) => deleteShoppingItem(ref, item.id),
                      child: CheckboxListTile(
                        value: item.purchased,
                        title: Text(
                          item.label,
                          style: item.purchased
                              ? const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                )
                              : null,
                        ),
                        subtitle: Text('${item.quantity} ${item.unit}'),
                        onChanged: (_) => togglePurchased(ref, item),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_home_outlined),
        label: Text(l10n.movePurchasedToPantry),
        onPressed: () => _movePurchasedToPantry(itemsAsync.value ?? []),
      ),
    );
  }

  Future<void> _add(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _controller.clear();
    await addShoppingItem(ref, trimmed);
  }

  Future<void> _movePurchasedToPantry(List<ShoppingItem> items) async {
    final l10n = AppLocalizations.of(context);
    final purchased = items.where((i) => i.purchased).toList();
    if (purchased.isEmpty) return;
    final inventoryId = ref.read(activeInventoryProvider);
    for (final item in purchased) {
      final product = item.barcode != null
          ? await ref
                .read(productDaoProvider)
                .getByBarcode(
                  await ref.read(databaseProvider.future),
                  item.barcode!,
                )
          : null;
      await addInventoryItem(
        ref,
        InventoryItem(
          id: 0,
          barcode: product?.barcode ?? 'manual-${item.label.hashCode}',
          inventoryId: inventoryId,
          quantity: item.quantity,
          unit: item.unit,
        ),
      );
      await deleteShoppingItem(ref, item.id);
    }
    if (mounted) SnackbarHelper.show(context, l10n.itemAdded);
  }
}
