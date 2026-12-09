/// Unit tests for the OFF HTTP client with a mocked http.Client: ETag/304,
/// gzip, 429/Retry-After and error mapping.
library;

import 'dart:convert';
import 'dart:io';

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
    test('maps a v3 product response to Product with etag', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response(
          offProductBody('7613035974685'),
          200,
          headers: {'etag': '"abc123"'},
        ),
      );
      final api = OffApiClient(client: client);
      final result = await api.fetchProduct('7613035974685');
      expect(result.product, isNotNull);
      expect(result.etag, '"abc123"');
      expect(result.notModified, isFalse);
      expect(result.rateLimited, isFalse);
      expect(result.product!.barcode, '7613035974685');
      expect(result.product!.name, 'Whole Milk');
      expect(result.product!.brand, 'DairyCo');
      expect(result.product!.quantity, '1 L');
      expect(result.product!.energyKcal, 50);
      expect(result.product!.proteinG, 3.3);
      expect(result.product!.nutriscoreGrade, 'b');
      expect(result.product!.source, 'api');
      expect(result.product!.lastSynced, isNotNull);
    });

    test('sends If-None-Match when an etag is provided', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async =>
            http.Response(offProductBody('1'), 200, headers: {'etag': '"v2"'}),
      );
      final api = OffApiClient(client: client);
      await api.fetchProduct('1', etag: '"v1"');
      final captured =
          verify(
                () => client.get(any(), headers: captureAny(named: 'headers')),
              ).captured.single
              as Map<String, String>;
      expect(captured['If-None-Match'], '"v1"');
      expect(captured['Accept-Encoding'], 'gzip');
    });

    test('returns notModified on 304 and echoes the etag', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response('', 304, headers: {'etag': '"v1"'}),
      );
      final api = OffApiClient(client: client);
      final result = await api.fetchProduct('1', etag: '"v1"');
      expect(result.notModified, isTrue);
      expect(result.product, isNull);
      expect(result.etag, '"v1"');
    });

    test('returns rateLimited on 429', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async =>
            http.Response('slow down', 429, headers: {'retry-after': '30'}),
      );
      final api = OffApiClient(client: client);
      final result = await api.fetchProduct('1');
      expect(result.rateLimited, isTrue);
      expect(result.product, isNull);
    });

    test('decodes gzip-encoded bodies', () async {
      final gzipped = gzip.encode(utf8.encode(offProductBody('42')));
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response.bytes(
          gzipped,
          200,
          headers: {'content-encoding': 'gzip'},
        ),
      );
      final api = OffApiClient(client: client);
      final result = await api.fetchProduct('42');
      expect(result.product?.name, 'Whole Milk');
    });

    test('returns empty result when product is unknown (status 0)', () async {
      when(() => client.get(any(), headers: any(named: 'headers'))).thenAnswer(
        (_) async => http.Response(offProductBody('000', status: 0), 200),
      );
      final api = OffApiClient(client: client);
      final result = await api.fetchProduct('000');
      expect(result.product, isNull);
    });

    test('returns empty result on non-200', () async {
      when(
        () => client.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('nope', 500));
      final api = OffApiClient(client: client);
      expect((await api.fetchProduct('1')).product, isNull);
    });

    test('returns empty result on network error', () async {
      when(
        () => client.get(any(), headers: any(named: 'headers')),
      ).thenThrow(http.ClientException('no network'));
      final api = OffApiClient(client: client);
      expect((await api.fetchProduct('1')).product, isNull);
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

    test('returns empty list on 429', () async {
      when(
        () => client.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('slow down', 429));
      final api = OffApiClient(client: client);
      expect(await api.searchProducts('milk'), isEmpty);
    });
  });
}
