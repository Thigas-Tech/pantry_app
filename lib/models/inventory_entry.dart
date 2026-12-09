/// An [InventoryItem] joined with its [Product], as rendered on the home
/// screen.
library;

import 'package:pantry_app/models/inventory_item.dart';
import 'package:pantry_app/models/product.dart';

/// An [InventoryItem] joined with its [Product], as shown on the home screen.
class InventoryEntry {
  /// Creates a joined inventory entry.
  const InventoryEntry({required this.item, required this.product});

  /// Creates a joined entry from a SQLite row produced by the inventory join.
  factory InventoryEntry.fromMap(Map<String, Object?> map) => InventoryEntry(
    item: InventoryItem.fromMap(map),
    product: Product.fromMap({
      'barcode': map['barcode']! as String,
      'name': map['product_name']! as String,
      'brand': map['brand'] as String?,
      'image_url': map['image_url'] as String?,
      'category': map['category'] as String?,
      'quantity': map['quantity_label'] as String?,
      'ingredients': map['ingredients'] as String?,
      'serving_size': map['serving_size'] as String?,
      'energy_kcal': map['energy_kcal'] as num?,
      'protein_g': map['protein_g'] as num?,
      'carbs_g': map['carbs_g'] as num?,
      'fat_g': map['fat_g'] as num?,
      'fiber_g': map['fiber_g'] as num?,
      'salt_g': map['salt_g'] as num?,
      'nutriscore_grade': map['nutriscore_grade'] as String?,
      'source': map['source'] as String? ?? 'api',
      'last_synced': map['last_synced'] as int?,
    }),
  );

  /// The stored item (quantity, expiry, location).
  final InventoryItem item;

  /// The product details (name, brand, nutrition, image).
  final Product product;
}
