/// An item stored in a pantry: product barcode plus quantity, unit, expiry date
/// and storage location.
library;

/// An item stored in a pantry: a product plus quantity, unit, expiry date
/// and storage location.
class InventoryItem {
  /// Creates an inventory item.
  const InventoryItem({
    required this.id,
    required this.barcode,
    required this.inventoryId,
    this.quantity = 1,
    this.unit = 'pieces',
    this.expiryDate,
    this.location = 'pantry',
    this.notes,
    this.dateAdded,
  });

  /// Creates an inventory item from a SQLite row.
  factory InventoryItem.fromMap(Map<String, Object?> map) => InventoryItem(
    id: map['id']! as int,
    barcode: map['barcode']! as String,
    inventoryId: map['inventory_id']! as int,
    quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
    unit: map['unit'] as String? ?? 'pieces',
    expiryDate: map['expiry_date'] as String?,
    location: map['location'] as String? ?? 'pantry',
    notes: map['notes'] as String?,
    dateAdded: map['date_added'] as int?,
  );

  /// Database id of the item.
  final int id;

  /// Barcode of the referenced product.
  final String barcode;

  /// Id of the pantry this item belongs to.
  final int inventoryId;

  /// How many units of the product are stored.
  final double quantity;

  /// Unit of the quantity (pieces, g, kg, ml, L, ...).
  final String unit;

  /// Expiry date in ISO-8601 format (yyyy-MM-dd), or null when unknown.
  final String? expiryDate;

  /// Storage location (pantry, fridge, freezer, ...).
  final String location;

  /// Free-form notes.
  final String? notes;

  /// Unix epoch milliseconds of when the item was added.
  final int? dateAdded;

  /// Converts the item to a SQLite row.
  Map<String, Object?> toMap() => {
    'id': id,
    'barcode': barcode,
    'inventory_id': inventoryId,
    'quantity': quantity,
    'unit': unit,
    'expiry_date': expiryDate,
    'location': location,
    'notes': notes,
    'date_added': dateAdded,
  };

  /// Returns a copy of this item with the given fields replaced.
  InventoryItem copyWith({
    int? id,
    String? barcode,
    int? inventoryId,
    double? quantity,
    String? unit,
    String? expiryDate,
    String? location,
    String? notes,
    int? dateAdded,
  }) => InventoryItem(
    id: id ?? this.id,
    barcode: barcode ?? this.barcode,
    inventoryId: inventoryId ?? this.inventoryId,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    expiryDate: expiryDate ?? this.expiryDate,
    location: location ?? this.location,
    notes: notes ?? this.notes,
    dateAdded: dateAdded ?? this.dateAdded,
  );
}
