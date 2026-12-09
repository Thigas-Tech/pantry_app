/// Riverpod providers for the Play Billing product catalog shown on the paywall
/// (empty when monetization is disabled for the build).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/services/purchase_gateway.dart';

/// Full store info for the Pro products, for the paywall UI.
///
/// Empty when monetization is disabled for this build (no `--dart-define`
/// product ids) or when the store is unavailable.
final proProductsProvider = FutureProvider<List<StoreProduct>>((ref) async {
  final ids = ref.watch(proProductIdsProvider);
  if (ids.isEmpty) return const [];
  final gateway = ref.watch(purchaseGatewayProvider);
  if (!await gateway.isAvailable()) return const [];
  final products = await gateway.queryProducts(ids.toSet());
  // Stable order: monthly, yearly, lifetime (AppConfig order).
  products.sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
  return products;
});
