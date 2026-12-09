/// Fake PurchaseGateway for tests: controllable availability, products and
/// purchase events, without touching the store.
library;

import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pantry_app/services/purchase_gateway.dart';

/// Fake [PurchaseGateway] for tests: no store, controllable products and
/// purchase events.
class FakePurchaseGateway implements PurchaseGateway {
  /// Creates the fake with optional [available] flag and [products].
  FakePurchaseGateway({this.available = true, List<StoreProduct>? products})
    : products = products ?? const [],
      events = StreamController<PurchaseEvent>.broadcast();

  /// Whether the fake store reports itself available.
  bool available;

  /// Products returned by [queryProducts].
  final List<StoreProduct> products;

  /// Broadcast stream behind [purchaseEvents].
  final StreamController<PurchaseEvent> events;

  /// Product ids passed to [buyNonConsumable].
  final List<String> purchases = [];

  /// Product ids passed to [completePurchase].
  final List<String> completed = [];

  /// How many times [restorePurchases] was called.
  int restoreCalls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<Set<String>> queryAvailableProductIds(Set<String> productIds) async =>
      productIds.intersection(products.map((p) => p.id).toSet());

  @override
  Future<List<StoreProduct>> queryProducts(Set<String> productIds) async =>
      products.where((p) => productIds.contains(p.id)).toList();

  @override
  Future<bool> buyNonConsumable(String productId) async {
    purchases.add(productId);
    return true;
  }

  @override
  Stream<PurchaseEvent> purchaseEvents() => events.stream;

  @override
  Future<void> completePurchase(PurchaseEvent event) async {
    completed.add(event.productId);
  }

  @override
  Future<void> restorePurchases() async {
    restoreCalls++;
  }
}

/// Builds a purchased [PurchaseEvent] for [productId].
PurchaseEvent purchasedEvent(String productId) => PurchaseEvent(
  productId: productId,
  status: PurchaseStatus.purchased,
  verificationData: 'token-$productId',
  transactionDate: '2026-12-08T00:00:00.000Z',
);
