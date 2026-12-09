/// Unit tests for the product protobuf roundtrip (toProto -> bytes ->
/// fromProto) used by the cache payload.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/generated/product_cache.pb.dart' as pb;
import 'package:pantry_app/models/product.dart';

void main() {
  group('Product protobuf roundtrip', () {
    test('full product survives toProto -> bytes -> fromProto', () {
      const product = Product(
        barcode: '7613035974685',
        name: 'Whole Milk',
        brand: 'DairyCo',
        imageUrl: 'https://img.example/1.jpg',
        category: 'Dairy',
        quantity: '1 L',
        ingredients: 'Milk',
        servingSize: '250 ml',
        energyKcal: 50,
        proteinG: 3.3,
        carbsG: 4.8,
        fatG: 1.5,
        fiberG: 0,
        saltG: 0.1,
        nutriscoreGrade: 'b',
        source: 'api',
        lastSynced: 1700000000000,
        etag: '"abc123"',
      );
      final bytes = product.toProto().writeToBuffer();
      final decoded = Product.fromProto(pb.CachedProduct.fromBuffer(bytes));
      expect(decoded.barcode, product.barcode);
      expect(decoded.name, product.name);
      expect(decoded.brand, product.brand);
      expect(decoded.imageUrl, product.imageUrl);
      expect(decoded.category, product.category);
      expect(decoded.quantity, product.quantity);
      expect(decoded.ingredients, product.ingredients);
      expect(decoded.servingSize, product.servingSize);
      expect(decoded.energyKcal, product.energyKcal);
      expect(decoded.proteinG, product.proteinG);
      expect(decoded.carbsG, product.carbsG);
      expect(decoded.fatG, product.fatG);
      expect(decoded.fiberG, product.fiberG);
      expect(decoded.saltG, product.saltG);
      expect(decoded.nutriscoreGrade, product.nutriscoreGrade);
      expect(decoded.source, product.source);
      expect(decoded.lastSynced, product.lastSynced);
      expect(decoded.etag, product.etag);
    });

    test('null fields stay absent (proto3 optional presence)', () {
      const product = Product(
        barcode: 'manual-1',
        name: 'Homemade jam',
        source: 'manual',
      );
      final proto = product.toProto();
      expect(proto.hasBrand(), isFalse);
      expect(proto.hasEnergyKcal(), isFalse);
      expect(proto.hasLastSynced(), isFalse);
      expect(proto.hasEtag(), isFalse);
      final decoded = Product.fromProto(proto);
      expect(decoded.brand, isNull);
      expect(decoded.energyKcal, isNull);
      expect(decoded.lastSynced, isNull);
      expect(decoded.etag, isNull);
      expect(decoded.source, 'manual');
    });
  });
}
