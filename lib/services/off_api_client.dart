import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/utils/logger.dart';

/// Thin HTTP client for the Open Food Facts v3 API.
///
/// Reads do not require authentication, but a descriptive User-Agent header
/// is mandatory per the OFF terms of use.
class OffApiClient {
  /// Creates the client with an optional injected [http.Client] for tests.
  OffApiClient({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://world.openfoodfacts.org';
  static const String _userAgent =
      'PantryApp/1.0 (offline-first pantry manager)';

  final http.Client _client;

  Map<String, String> get _headers => {'User-Agent': _userAgent};

  /// Fetches the product for [barcode] from Open Food Facts.
  ///
  /// Returns null when the product is unknown (status 404 or status != 1).
  Future<Product?> fetchProduct(
    String barcode, {
    String language = 'en',
  }) async {
    final uri = Uri.parse('$_baseUrl/api/v3/product/$barcode').replace(
      queryParameters: {
        'fields': [
          'code',
          'product_name',
          'product_name_$language',
          'brands',
          'image_front_small_url',
          'categories',
          'quantity',
          'ingredients_text',
          'serving_size',
          'nutriments',
          'nutriscore_grade',
        ].join(','),
        'lc': language,
      },
    );
    try {
      final response = await _client.get(uri, headers: _headers);
      if (response.statusCode != 200) {
        logWarning('OFF lookup for $barcode returned ${response.statusCode}');
        return null;
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['status'] != 1) return null;
      final raw = body['product'] as Map<String, dynamic>?;
      if (raw == null) return null;
      return _productFromOff(raw, barcode, language);
    } on Exception catch (error, stackTrace) {
      logError('OFF lookup for $barcode failed', error, stackTrace);
      return null;
    }
  }

  /// Searches products by [query] text (name/brand), returning up to 20.
  Future<List<Product>> searchProducts(
    String query, {
    String language = 'en',
  }) async {
    final uri = Uri.parse('$_baseUrl/cgi/search.pl').replace(
      queryParameters: {
        'search_terms': query,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '20',
        'fields': [
          'code',
          'product_name',
          'brands',
          'image_front_small_url',
          'nutriscore_grade',
        ].join(','),
        'lc': language,
      },
    );
    try {
      final response = await _client.get(uri, headers: _headers);
      if (response.statusCode != 200) return [];
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final products = body['products'] as List<dynamic>? ?? [];
      return products
          .map(
            (raw) => _productFromOff(
              raw as Map<String, dynamic>,
              (raw['code'] as String?) ?? '',
              language,
            ),
          )
          .whereType<Product>()
          .toList();
    } on Exception catch (error, stackTrace) {
      logError("OFF search for '$query' failed", error, stackTrace);
      return [];
    }
  }

  Product? _productFromOff(
    Map<String, dynamic> raw,
    String barcode,
    String language,
  ) {
    final name =
        (raw['product_name_$language'] as String?)?.trim().isNotEmpty ?? false
        ? (raw['product_name_$language'] as String).trim()
        : (raw['product_name'] as String?)?.trim();
    if (name == null || name.isEmpty || barcode.isEmpty) return null;
    final nutriments = raw['nutriments'] as Map<String, dynamic>? ?? {};
    return Product(
      barcode: barcode,
      name: name,
      brand: (raw['brands'] as String?)?.split(',').first.trim(),
      imageUrl: raw['image_front_small_url'] as String?,
      category: (raw['categories'] as String?)?.split(',').first.trim(),
      quantity: raw['quantity'] as String?,
      ingredients: raw['ingredients_text'] as String?,
      servingSize: raw['serving_size'] as String?,
      energyKcal: (nutriments['energy-kcal_100g'] as num?)?.toDouble(),
      proteinG: (nutriments['proteins_100g'] as num?)?.toDouble(),
      carbsG: (nutriments['carbohydrates_100g'] as num?)?.toDouble(),
      fatG: (nutriments['fat_100g'] as num?)?.toDouble(),
      fiberG: (nutriments['fiber_100g'] as num?)?.toDouble(),
      saltG: (nutriments['salt_100g'] as num?)?.toDouble(),
      nutriscoreGrade: raw['nutriscore_grade'] as String?,
      source: 'api',
      lastSynced: DateTime.now().millisecondsSinceEpoch,
    );
  }
}
