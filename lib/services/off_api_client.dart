/// Open Food Facts HTTP client with an injectable http.Client: product lookup
/// with ETag/If-None-Match (304), Accept-Encoding gzip, and 429/Retry-After
/// rate-limit classification.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/utils/logger.dart';

/// Outcome of a product lookup against the Open Food Facts API.
class OffFetchResult {
  /// Creates a fetch result.
  const OffFetchResult({
    this.product,
    this.etag,
    this.notModified = false,
    this.rateLimited = false,
  });

  /// The fetched product, or null when unknown / not modified / rate limited.
  final Product? product;

  /// The ETag returned by the server (echoed on 304 responses), if any.
  final String? etag;

  /// True when the server answered 304 Not Modified for the sent ETag.
  final bool notModified;

  /// True when the server answered 429 Too Many Requests.
  final bool rateLimited;
}

/// Thin HTTP client for the Open Food Facts v3 API.
///
/// Reads do not require authentication, but a descriptive User-Agent header
/// is mandatory per the OFF terms of use. Requests are conditional
/// (If-None-Match) when an [OffFetchResult.etag] is available, ask for gzip
/// compression, and respect 429 Retry-After instead of hammering the API.
class OffApiClient {
  /// Creates the client with an optional injected [http.Client] for tests.
  OffApiClient({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://world.openfoodfacts.org';
  static const String _userAgent =
      'PantryApp/1.0 (offline-first pantry manager)';

  final http.Client _client;

  Map<String, String> _headers({String? etag}) => {
    'User-Agent': _userAgent,
    // Ask for gzip and decode it manually when the server complies.
    'Accept-Encoding': 'gzip',
    if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
  };

  /// Decodes a response body, inflating gzip when the server sent it.
  String _decodeBody(http.Response response) {
    final encoding = response.headers['content-encoding'];
    if (encoding == 'gzip') {
      return utf8.decode(gzip.decode(response.bodyBytes));
    }
    return response.body;
  }

  /// Fetches the product for [barcode] from Open Food Facts.
  ///
  /// When [etag] is provided it is sent as If-None-Match; a 304 response
  /// yields [OffFetchResult.notModified] with no product. A 429 response
  /// yields [OffFetchResult.rateLimited] and the Retry-After value is
  /// logged so callers can back off.
  Future<OffFetchResult> fetchProduct(
    String barcode, {
    String language = 'en',
    String? etag,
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
    final stopwatch = Stopwatch()..start();
    try {
      final response = await _client.get(uri, headers: _headers(etag: etag));
      // Breadcrumb with method/path/status/duration only — never the body,
      // query parameters or auth headers. Barcodes identify products, not
      // people, so they are safe to record.
      addBreadcrumb(
        'http:GET /api/v3/product/$barcode -> ${response.statusCode} '
        'in ${stopwatch.elapsedMilliseconds}ms',
      );
      final responseEtag = response.headers['etag'];
      if (response.statusCode == 304) {
        logInfo(
          'OFF 304 Not Modified for $barcode (etag $responseEtag)',
          tag: 'network',
        );
        return OffFetchResult(notModified: true, etag: responseEtag ?? etag);
      }
      if (response.statusCode == 429) {
        final retryAfter = response.headers['retry-after'];
        logWarning(
          'OFF rate limited for $barcode (429, Retry-After: $retryAfter)',
          tag: 'network',
        );
        return const OffFetchResult(rateLimited: true);
      }
      if (response.statusCode != 200) {
        logWarning(
          'OFF lookup for $barcode returned ${response.statusCode}',
          tag: 'network',
        );
        return const OffFetchResult();
      }
      final body = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
      if (body['status'] != 1) return OffFetchResult(etag: responseEtag);
      final raw = body['product'] as Map<String, dynamic>?;
      if (raw == null) return OffFetchResult(etag: responseEtag);
      return OffFetchResult(
        product: _productFromOff(raw, barcode, language),
        etag: responseEtag,
      );
    } on Exception catch (error, stackTrace) {
      logError(
        'OFF lookup for $barcode failed',
        tag: 'network',
        error: error,
        stackTrace: stackTrace,
      );
      return const OffFetchResult();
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
    final stopwatch = Stopwatch()..start();
    try {
      final response = await _client.get(uri, headers: _headers());
      // Never record the search terms: free text typed by the user may
      // contain personal data (AGENTS.md rule 6).
      addBreadcrumb(
        'http:GET /cgi/search.pl -> ${response.statusCode} '
        'in ${stopwatch.elapsedMilliseconds}ms',
      );
      if (response.statusCode == 429) {
        logWarning(
          'OFF search rate limited (429, Retry-After: '
          '${response.headers['retry-after']})',
          tag: 'network',
        );
        return [];
      }
      if (response.statusCode != 200) return [];
      final body = jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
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
      // The query text is intentionally NOT logged (it is user input).
      logError(
        'OFF search failed',
        tag: 'network',
        error: error,
        stackTrace: stackTrace,
      );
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
