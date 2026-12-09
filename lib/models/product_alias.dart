/// Ask-once mapping of a store receipt item (CNPJ + cProd + normalized
/// description) to an app product barcode.
library;

/// Maps a store-internal receipt item (store CNPJ + `cProd` + normalized
/// description) to an app product barcode, so the app asks the user only once
/// per product per store ("ask once").
class ProductAlias {
  /// Creates an alias row.
  const ProductAlias({
    required this.storeCnpj,
    required this.cprod,
    required this.descriptionNorm,
    required this.barcode,
    required this.createdAt,
    this.id,
  });

  /// Creates an alias from a SQLite row.
  factory ProductAlias.fromMap(Map<String, Object?> map) => ProductAlias(
    id: map['id'] as int?,
    storeCnpj: map['store_cnpj']! as String,
    cprod: map['cprod']! as String,
    descriptionNorm: map['description_norm']! as String,
    barcode: map['barcode']! as String,
    createdAt: map['created_at']! as int,
  );

  /// Row id (null before insert).
  final int? id;

  /// Store CNPJ (`emit/CNPJ` of the receipt).
  final String storeCnpj;

  /// Store-internal product code (`cProd`).
  final String cprod;

  /// Normalized description — see [normalizeDescription].
  final String descriptionNorm;

  /// App product barcode this item maps to.
  final String barcode;

  /// When the alias was created (epoch ms).
  final int createdAt;

  /// Converts to a SQLite row (without the id on insert).
  Map<String, Object?> toMap() => {
    'store_cnpj': storeCnpj,
    'cprod': cprod,
    'description_norm': descriptionNorm,
    'barcode': barcode,
    'created_at': createdAt,
  };

  /// Normalizes a receipt description for alias matching: lowercase, accents
  /// and punctuation removed, whitespace collapsed — so "ARROZ TIPO 1" and
  /// "arroz tipo1" map to the same key.
  static String normalizeDescription(String input) {
    var s = input.toLowerCase().trim();
    s = s.replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
    for (final entry in _diacritics.entries) {
      s = s.replaceAll(entry.key, entry.value);
    }
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static const Map<String, String> _diacritics = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
}
