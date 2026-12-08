import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/inventory_entry.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/providers/shopping_list_provider.dart';
import 'package:pantry_app/screens/add_to_inventory_screen.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';
import 'package:pantry_app/widgets/nutriscore_badge.dart';

/// Product detail screen. Shows product info and allows adding the product
/// to the active pantry or to the shopping list.
class ProductDetailScreen extends ConsumerWidget {
  /// Creates the screen from a joined inventory entry.
  const ProductDetailScreen({required this.entry, super.key}) : product = null;

  /// Creates the screen from a bare product (for example after a scan).
  const ProductDetailScreen.fromProduct({required this.product, super.key})
    : entry = null;

  /// The joined entry, when opened from the home list.
  final InventoryEntry? entry;

  /// The bare product, when opened from the scanner.
  final Product? product;

  Product get _product => entry?.product ?? product!;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final p = _product;
    final existing = entry?.item;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.productDetail)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    p.imageUrl!,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.image_not_supported, size: 80),
                  ),
                )
              else
                const Icon(Icons.inventory_2_outlined, size: 80),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: Theme.of(context).textTheme.titleLarge),
                    if (p.brand != null)
                      Text(
                        p.brand!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    const SizedBox(height: 4),
                    NutriScoreBadge(grade: p.nutriscoreGrade),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (p.category != null) _row(l10n.category, p.category!),
          if (p.quantity != null) _row(l10n.quantityLabel, p.quantity!),
          if (p.servingSize != null) _row(l10n.servingSize, p.servingSize!),
          if (p.ingredients != null) ...[
            const SizedBox(height: 16),
            Text(
              l10n.ingredients,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(p.ingredients!),
          ],
          const SizedBox(height: 16),
          Text(
            l10n.nutritionPer100,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          _nutritionTable(l10n, p),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.add_home_outlined),
            label: Text(l10n.addToPantry),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    AddToInventoryScreen(product: p, existing: existing),
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.add_shopping_cart),
            label: Text(l10n.addItem),
            onPressed: () async {
              await addShoppingItem(ref, p.name);
              if (context.mounted) {
                SnackbarHelper.show(context, l10n.addedToShoppingList);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );

  Widget _nutritionTable(AppLocalizations l10n, Product p) => Table(
    columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth()},
    children: [
      _nutrient(l10n.energy, p.energyKcal, 'kcal'),
      _nutrient(l10n.protein, p.proteinG, 'g'),
      _nutrient(l10n.carbs, p.carbsG, 'g'),
      _nutrient(l10n.fat, p.fatG, 'g'),
      _nutrient(l10n.fiber, p.fiberG, 'g'),
      _nutrient(l10n.salt, p.saltG, 'g'),
    ],
  );

  TableRow _nutrient(String label, double? value, String unit) => TableRow(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(label),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(value == null ? '—' : '$value $unit'),
      ),
    ],
  );
}
