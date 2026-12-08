import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

/// A purchase event surfaced by [PurchaseGateway.purchaseEvents].
class PurchaseEvent {
  /// Creates a purchase event.
  const PurchaseEvent({
    required this.productId,
    required this.status,
    required this.verificationData,
    required this.transactionDate,
  });

  /// The Play Billing product id.
  final String productId;

  /// The purchase status (purchased, restored, pending, canceled, error).
  final PurchaseStatus status;

  /// Raw purchase verification data. Never log this; only a hash of it may
  /// be persisted (see `ProEntitlement`).
  final String verificationData;

  /// Transaction date as an ISO-8601 string, may be empty.
  final String transactionDate;
}

/// Abstraction over the store purchase flow so tests can fake it (same
/// pattern as `OffApiClient` injecting `http.Client`).
abstract class PurchaseGateway {
  /// Whether the store is available on this device.
  Future<bool> isAvailable();

  /// Returns the subset of [productIds] that the store knows about.
  Future<Set<String>> queryAvailableProductIds(Set<String> productIds);

  /// Starts a non-consumable purchase for [productId]. Returns true when the
  /// purchase flow was started.
  Future<bool> buyNonConsumable(String productId);

  /// Emits purchase updates (purchased / restored / failed).
  Stream<PurchaseEvent> purchaseEvents();

  /// Acknowledges/consumes a completed purchase. Android auto-refunds
  /// uncompleted purchases after 3 days, so this must always be called.
  Future<void> completePurchase(PurchaseEvent event);

  /// Asks the store to re-deliver past non-consumable purchases.
  Future<void> restorePurchases();
}

/// [PurchaseGateway] backed by the official `in_app_purchase` plugin
/// (Google Play Billing on Android).
class InAppPurchaseGateway implements PurchaseGateway {
  /// Creates the gateway around [InAppPurchase.instance] (injectable for
  /// tests).
  InAppPurchaseGateway({InAppPurchase? store})
    : _store = store ?? InAppPurchase.instance;

  final InAppPurchase _store;

  @override
  Future<bool> isAvailable() => _store.isAvailable();

  @override
  Future<Set<String>> queryAvailableProductIds(Set<String> productIds) async {
    final response = await _store.queryProductDetails(productIds);
    return response.productDetails.map((p) => p.id).toSet();
  }

  @override
  Future<bool> buyNonConsumable(String productId) async {
    final response = await _store.queryProductDetails({productId});
    final product = response.productDetails
        .where((p) => p.id == productId)
        .firstOrNull;
    if (product == null) return false;
    return _store.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  @override
  Stream<PurchaseEvent> purchaseEvents() => _store.purchaseStream
      .map(
        (purchases) => purchases
            .map(
              (p) => PurchaseEvent(
                productId: p.productID,
                status: p.status,
                verificationData: p.verificationData.serverVerificationData,
                transactionDate: p.transactionDate ?? '',
              ),
            )
            .toList(),
      )
      .expand((batch) => batch);

  @override
  Future<void> completePurchase(PurchaseEvent event) async {
    // Rebuild a minimal PurchaseDetails for completePurchase; the plugin
    // only needs productID + verificationData to acknowledge.
    await _store.completePurchase(
      PurchaseDetails(
        productID: event.productId,
        status: event.status,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: event.verificationData,
          source: 'play',
        ),
        transactionDate: event.transactionDate,
      ),
    );
  }

  @override
  Future<void> restorePurchases() => _store.restorePurchases();
}
