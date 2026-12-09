/// An item on a pantry's shopping list.
library;

/// An item on the shopping list of a pantry.
class ShoppingItem {
  /// Creates a shopping item.
  const ShoppingItem({
    required this.id,
    required this.inventoryId,
    required this.label,
    this.barcode,
    this.quantity = 1,
    this.unit = 'pieces',
    this.purchased = false,
    this.sortOrder = 0,
  });

  /// Creates a shopping item from a SQLite row.
  factory ShoppingItem.fromMap(Map<String, Object?> map) => ShoppingItem(
    id: map['id']! as int,
    inventoryId: map['inventory_id']! as int,
    label: map['label']! as String,
    barcode: map['barcode'] as String?,
    quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
    unit: map['unit'] as String? ?? 'pieces',
    purchased: (map['purchased'] as int? ?? 0) == 1,
    sortOrder: map['sort_order'] as int? ?? 0,
  );

  /// Database id of the item.
  final int id;

  /// Id of the pantry this shopping item belongs to.
  final int inventoryId;

  /// Free-text label (product name or arbitrary text).
  final String label;

  /// Barcode of the referenced cached product, when the item comes from a
  /// known product.
  final String? barcode;

  /// Desired quantity.
  final double quantity;

  /// Unit of the quantity.
  final String unit;

  /// Whether the item has been purchased.
  final bool purchased;

  /// Position in the list; lower values sort first.
  final int sortOrder;

  /// Converts the item to a SQLite row.
  Map<String, Object?> toMap() => {
    'id': id,
    'inventory_id': inventoryId,
    'label': label,
    'barcode': barcode,
    'quantity': quantity,
    'unit': unit,
    'purchased': purchased ? 1 : 0,
    'sort_order': sortOrder,
  };

  /// Returns a copy of this item with the given fields replaced.
  ShoppingItem copyWith({
    int? id,
    int? inventoryId,
    String? label,
    String? barcode,
    double? quantity,
    String? unit,
    bool? purchased,
    int? sortOrder,
  }) => ShoppingItem(
    id: id ?? this.id,
    inventoryId: inventoryId ?? this.inventoryId,
    label: label ?? this.label,
    barcode: barcode ?? this.barcode,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    purchased: purchased ?? this.purchased,
    sortOrder: sortOrder ?? this.sortOrder,
  );
}
