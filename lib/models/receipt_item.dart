/// One line item of a fiscal receipt (det/prod in the NFC-e XML).
library;

/// One line item of a fiscal receipt (`det/prod` in the NFC-e XML).
class ReceiptItem {
  /// Creates a receipt item row.
  const ReceiptItem({
    required this.chaveAcesso,
    required this.cprod,
    required this.description,
    required this.quantity,
    this.id,
    this.cean,
    this.unit,
    this.unitPrice,
    this.totalPrice,
    this.resolvedBarcode,
    this.needsReview = true,
    this.inventoryItemId,
  });

  /// Creates a receipt item from a SQLite row.
  factory ReceiptItem.fromMap(Map<String, Object?> map) => ReceiptItem(
    id: map['id'] as int?,
    chaveAcesso: map['chave_acesso']! as String,
    cprod: map['cprod']! as String,
    cean: map['cean'] as String?,
    description: map['description']! as String,
    quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
    unit: map['unit'] as String?,
    unitPrice: (map['unit_price'] as num?)?.toDouble(),
    totalPrice: (map['total_price'] as num?)?.toDouble(),
    resolvedBarcode: map['resolved_barcode'] as String?,
    needsReview: (map['needs_review'] as int? ?? 1) == 1,
    inventoryItemId: map['inventory_item_id'] as int?,
  );

  /// Row id (null before insert).
  final int? id;

  /// Access key of the parent receipt.
  final String chaveAcesso;

  /// Store-internal product code (`cProd`).
  final String cprod;

  /// Barcode from the receipt (`cEAN`); 'SEM GTIN' means no barcode.
  final String? cean;

  /// Product description (`xProd`).
  final String description;

  /// Quantity (`qCom`).
  final double quantity;

  /// Unit (`uCom`).
  final String? unit;

  /// Unit price (`vUnCom`).
  final double? unitPrice;

  /// Line total (`vProd`).
  final double? totalPrice;

  /// App barcode this item was resolved to (cache hit or alias), if any.
  final String? resolvedBarcode;

  /// True while the user has not identified the product yet.
  final bool needsReview;

  /// Inventory row created on import, if any.
  final int? inventoryItemId;

  /// Converts to a SQLite row (without the id on insert).
  Map<String, Object?> toMap() => {
    'chave_acesso': chaveAcesso,
    'cprod': cprod,
    'cean': cean,
    'description': description,
    'quantity': quantity,
    'unit': unit,
    'unit_price': unitPrice,
    'total_price': totalPrice,
    'resolved_barcode': resolvedBarcode,
    'needs_review': needsReview ? 1 : 0,
    'inventory_item_id': inventoryItemId,
  };
}
