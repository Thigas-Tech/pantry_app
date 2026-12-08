import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:pantry_app/services/off_api_client.dart';

class _MockClient extends Mock implements http.Client {}

/// Builds a fake OFF v3 product response body.
String offProductBody(String barcode, {int status = 1}) => jsonEncode({
  'status': status,
  'product': {
    'code': barcode,
    'product_name': 'Whole Milk',
    'brands': 'DairyCo',
    'image_front_small_url': 'https://img.example/$barcode.jpg',
    'categories': 'Dairy',
    'quantity': '1 L',
    'serving_size': '250 ml',
    'ingredients_text': 'Milk',
    'nutriments': {
      'energy-kcal_100g': 50,
      'proteins_100g': 3.3,
      'carbohydrates_100g': 4.8,
      'fat_100g': 1.5,
      'fiber_100g': 0,
      'salt_100g': 0.1,
    },
    'nutriscore_grade': 'b',
  },
});

void main() {
  late _MockClient client;

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.invalid'));
  });

  setUp(() {
    client = _MockClient();
  });

  group('fetchProduct', () {
    test('maps a v3 product response to Product', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response(offProductBody('7613035974685'), 200),
      );
      final api = OffApiClient(client: client);
      final product = await api.fetchProduct('7613035974685');
      expect(product, isNotNull);
      expect(product!.barcode, '7613035974685');
      expect(product.name, 'Whole Milk');
      expect(product.brand, 'DairyCo');
      expect(product.quantity, '1 L');
      expect(product.energyKcal, 50);
      expect(product.proteinG, 3.3);
      expect(product.nutriscoreGrade, 'b');
      expect(product.source, 'api');
      expect(product.lastSynced, isNotNull);
    });

    test('returns null when product is unknown (status 0)', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response(offProductBody('000', status: 0), 200),
      );
      final api = OffApiClient(client: client);
      expect(await api.fetchProduct('000'), isNull);
    });

    test('returns null on non-200', () async {
      when(
        () => client.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('nope', 500));
      final api = OffApiClient(client: client);
      expect(await api.fetchProduct('1'), isNull);
    });

    test('returns null on network error', () async {
      when(
        () => client.get(any(), headers: any(named: 'headers')),
      ).thenThrow(http.ClientException('no network'));
      final api = OffApiClient(client: client);
      expect(await api.fetchProduct('1'), isNull);
    });
  });

  group('searchProducts', () {
    test('parses the search.pl response', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'products': [
              {'code': '111', 'product_name': 'Milk', 'brands': 'DairyCo'},
            ],
          }),
          200,
        ),
      );
      final api = OffApiClient(client: client);
      final results = await api.searchProducts('milk');
      expect(results, hasLength(1));
      expect(results.first.barcode, '111');
      expect(results.first.name, 'Milk');
    });
  });
}
