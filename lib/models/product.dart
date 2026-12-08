/// A product known to the app, either fetched from Open Food Facts or
/// entered manually by the user.
class Product {
  /// Creates a product.
  const Product({
    required this.barcode,
    required this.name,
    required this.source,
    this.brand,
    this.imageUrl,
    this.category,
    this.quantity,
    this.ingredients,
    this.servingSize,
    this.energyKcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.saltG,
    this.nutriscoreGrade,
    this.lastSynced,
  });

  /// Creates a product from a SQLite row.
  factory Product.fromMap(Map<String, Object?> map) => Product(
    barcode: map['barcode']! as String,
    name: map['name']! as String,
    brand: map['brand'] as String?,
    imageUrl: map['image_url'] as String?,
    category: map['category'] as String?,
    quantity: map['quantity'] as String?,
    ingredients: map['ingredients'] as String?,
    servingSize: map['serving_size'] as String?,
    energyKcal: (map['energy_kcal'] as num?)?.toDouble(),
    proteinG: (map['protein_g'] as num?)?.toDouble(),
    carbsG: (map['carbs_g'] as num?)?.toDouble(),
    fatG: (map['fat_g'] as num?)?.toDouble(),
    fiberG: (map['fiber_g'] as num?)?.toDouble(),
    saltG: (map['salt_g'] as num?)?.toDouble(),
    nutriscoreGrade: map['nutriscore_grade'] as String?,
    source: map['source'] as String? ?? 'api',
    lastSynced: map['last_synced'] as int?,
  );

  /// The barcode (EAN/UPC) identifying the product. Manual products use a
  /// synthetic barcode prefixed with 'manual-'.
  final String barcode;

  /// Display name of the product.
  final String name;

  /// Brand or manufacturer, when known.
  final String? brand;

  /// Remote image URL (Open Food Facts CDN), when known.
  final String? imageUrl;

  /// Primary category label, when known.
  final String? category;

  /// Package quantity as displayed on the label (for example '500 g').
  final String? quantity;

  /// Ingredients list text, when known.
  final String? ingredients;

  /// Serving size label (for example '30 g').
  final String? servingSize;

  /// Energy per 100 g / 100 ml in kilocalories.
  final double? energyKcal;

  /// Protein per 100 g / 100 ml in grams.
  final double? proteinG;

  /// Carbohydrates per 100 g / 100 ml in grams.
  final double? carbsG;

  /// Fat per 100 g / 100 ml in grams.
  final double? fatG;

  /// Fiber per 100 g / 100 ml in grams.
  final double? fiberG;

  /// Salt per 100 g / 100 ml in grams.
  final double? saltG;

  /// Nutri-Score grade letter (a to e), when applicable.
  final String? nutriscoreGrade;

  /// Where this product came from: 'api' (Open Food Facts) or 'manual'.
  final String source;

  /// Unix epoch milliseconds of the last successful sync with Open Food
  /// Facts, or null when never synced.
  final int? lastSynced;

  /// Converts the product to a SQLite row.
  Map<String, Object?> toMap() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'image_url': imageUrl,
    'category': category,
    'quantity': quantity,
    'ingredients': ingredients,
    'serving_size': servingSize,
    'energy_kcal': energyKcal,
    'protein_g': proteinG,
    'carbs_g': carbsG,
    'fat_g': fatG,
    'fiber_g': fiberG,
    'salt_g': saltG,
    'nutriscore_grade': nutriscoreGrade,
    'source': source,
    'last_synced': lastSynced,
  };

  /// Returns a copy of this product with the given fields replaced.
  Product copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? imageUrl,
    String? category,
    String? quantity,
    String? ingredients,
    String? servingSize,
    double? energyKcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
    double? fiberG,
    double? saltG,
    String? nutriscoreGrade,
    String? source,
    int? lastSynced,
  }) => Product(
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    imageUrl: imageUrl ?? this.imageUrl,
    category: category ?? this.category,
    quantity: quantity ?? this.quantity,
    ingredients: ingredients ?? this.ingredients,
    servingSize: servingSize ?? this.servingSize,
    energyKcal: energyKcal ?? this.energyKcal,
    proteinG: proteinG ?? this.proteinG,
    carbsG: carbsG ?? this.carbsG,
    fatG: fatG ?? this.fatG,
    fiberG: fiberG ?? this.fiberG,
    saltG: saltG ?? this.saltG,
    nutriscoreGrade: nutriscoreGrade ?? this.nutriscoreGrade,
    source: source ?? this.source,
    lastSynced: lastSynced ?? this.lastSynced,
  );
}
