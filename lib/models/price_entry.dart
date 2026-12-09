/// A single recorded price of a product at a store; the barcode intentionally
/// has no foreign key so history survives cache pruning.
library;

/// A single recorded price of a product at a store.
///
/// Price entries are never deleted when the product cache is pruned: the
/// barcode column intentionally has no foreign key to `products`.
class PriceEntry {
  /// Creates a price entry.
  const PriceEntry({
    required this.barcode,
    required this.storeId,
    required this.storeName,
    required this.price,
    required this.purchasedAt,
    this.id,
    this.currency = 'BRL',
    this.quantity,
    this.unit,
    this.discount,
    this.receiptImagePath,
    this.inventoryId,
    this.syncStatus = 'local_only',
    this.remoteId,
  });

  /// Creates a price entry from a SQLite row.
  factory PriceEntry.fromMap(Map<String, Object?> map) => PriceEntry(
    id: map['id'] as int?,
    barcode: map['barcode']! as String,
    storeId: map['store_id']! as int,
    storeName: map['store_name']! as String,
    price: (map['price']! as num).toDouble(),
    purchasedAt: map['purchased_at']! as int,
    currency: map['currency'] as String? ?? 'BRL',
    quantity: (map['quantity'] as num?)?.toDouble(),
    unit: map['unit'] as String?,
    discount: (map['discount'] as num?)?.toDouble(),
    receiptImagePath: map['receipt_image_path'] as String?,
    inventoryId: map['inventory_id'] as int?,
    syncStatus: map['sync_status'] as String? ?? 'local_only',
    remoteId: map['remote_id'] as String?,
  );

  /// Database id (null before the first insert).
  final int? id;

  /// Barcode of the product (no FK on purpose — prices outlive the cache).
  final String barcode;

  /// Id of the store in the `stores` table.
  final int storeId;

  /// Snapshot of the store name, so history survives store renames.
  final String storeName;

  /// Unit price paid, in [currency].
  final double price;

  /// Unix epoch milliseconds of the purchase.
  final int purchasedAt;

  /// ISO 4217 currency code (default BRL).
  final String currency;

  /// Package quantity (for example 1.0 for '1 L'), used to normalize
  /// price-per-unit comparisons between stores.
  final double? quantity;

  /// Unit of [quantity] (for example 'L', 'kg', 'pieces').
  final String? unit;

  /// Discount applied to this purchase, in [currency], if any.
  final double? discount;

  /// Local WebP path of the receipt photo, if any.
  final String? receiptImagePath;

  /// Inventory the purchase was recorded against, if any.
  final int? inventoryId;

  /// Outbox state for the future gRPC backend: local_only → pending →
  /// synced / failed.
  final String syncStatus;

  /// Id assigned by the remote backend once synced.
  final String? remoteId;

  /// Converts the entry to a SQLite row (without the id on insert).
  Map<String, Object?> toMap() => {
    'barcode': barcode,
    'store_id': storeId,
    'store_name': storeName,
    'price': price,
    'purchased_at': purchasedAt,
    'currency': currency,
    'quantity': quantity,
    'unit': unit,
    'discount': discount,
    'receipt_image_path': receiptImagePath,
    'inventory_id': inventoryId,
    'sync_status': syncStatus,
    'remote_id': remoteId,
  };

  /// Price per unit for cross-store comparison, or null when the package
  /// quantity is unknown.
  double? get pricePerUnit {
    final q = quantity;
    if (q == null || q <= 0) return null;
    return price / q;
  }
}
