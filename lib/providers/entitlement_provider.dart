/// Riverpod providers for the Pantry Pro entitlement: purchase gateway, cached
/// entitlement, restore-on-launch and the pantry-limit gating state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pantry_app/config.dart';
import 'package:pantry_app/models/pro_entitlement.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/services/purchase_gateway.dart';
import 'package:pantry_app/utils/logger.dart';

/// The purchase gateway (fakeable in tests, like `OffApiClient`'s
/// injectable `http.Client`).
final purchaseGatewayProvider = Provider<PurchaseGateway>(
  (ref) => InAppPurchaseGateway(),
);

/// The cached Pro entitlement, or null when the user is not Pro.
///
/// The entitlement is granted when a purchase/restore event for one of
/// [AppConfig.proProductIds] arrives with status `purchased` or `restored`,
/// and persisted in SharedPreferences so it survives restarts.
final entitlementProvider =
    NotifierProvider<EntitlementNotifier, ProEntitlement?>(
      EntitlementNotifier.new,
    );

/// Notifier backing [entitlementProvider].
class EntitlementNotifier extends Notifier<ProEntitlement?> {
  @override
  ProEntitlement? build() {
    _load();
    _listenToPurchases();
    return null;
  }

  Future<void> _load() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    if (!ref.mounted) return;
    state = ProEntitlement.fromJsonString(
      prefs.getString(SettingsKeys.entitlementPro),
    );
  }

  void _listenToPurchases() {
    final gateway = ref.read(purchaseGatewayProvider);
    final productIds = ref.read(proProductIdsProvider);
    gateway.purchaseEvents().listen((event) async {
      if (event.status != PurchaseStatus.purchased &&
          event.status != PurchaseStatus.restored) {
        return;
      }
      if (!productIds.contains(event.productId)) return;
      await gateway.completePurchase(event);
      await _grant(event);
    });
  }

  Future<void> _grant(PurchaseEvent event) async {
    final entitlement = ProEntitlement(
      productId: event.productId,
      purchasedAt: DateTime.now().millisecondsSinceEpoch,
      verificationHash: _hash(event.verificationData),
    );
    if (!ref.mounted) return;
    state = entitlement;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(
      SettingsKeys.entitlementPro,
      entitlement.toJsonString(),
    );
    logInfo('Pro entitlement granted (${event.productId})', tag: 'iap');
  }

  /// Re-asks the store for past purchases (Play requirement for
  /// non-consumables) and refreshes the cached entitlement. Returns false
  /// when the store is unavailable or the call fails (never throws).
  Future<bool> restore() async {
    try {
      final gateway = ref.read(purchaseGatewayProvider);
      if (!await gateway.isAvailable()) {
        logWarning('Store unavailable for restore', tag: 'iap');
        return false;
      }
      await gateway.restorePurchases();
      return true;
    } on Exception catch (error, stackTrace) {
      logWarning(
        'restorePurchases failed: $error',
        tag: 'iap',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Revokes the local entitlement (e.g. refund detected later).
  Future<void> revoke() async {
    state = null;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.remove(SettingsKeys.entitlementPro);
  }

  /// Stable, non-reversible hash of the verification data — the raw token
  /// must never be logged or persisted.
  static String _hash(String data) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < data.length; i++) {
      hash ^= data.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }
}

/// Convenience provider: whether the user currently has Pro.
final isProProvider = Provider<bool>(
  (ref) => ref.watch(entitlementProvider) != null,
);

/// The Play Billing product ids that grant Pro (from `--dart-define` in
/// release builds; overridable in tests).
final proProductIdsProvider = Provider<List<String>>(
  (ref) => AppConfig.proProductIds,
);

/// How many pantries the free tier may create.
const freePantryLimit = 2;

/// Whether the user may create another pantry: Pro is unlimited; free is
/// limited to [freePantryLimit]. Existing pantries are never removed
/// (grandfathered users keep all of theirs).
final canCreatePantryProvider = Provider<bool>((ref) {
  if (ref.watch(isProProvider)) return true;
  return ref
      .watch(pantriesProvider)
      .maybeWhen(
        data: (pantries) => pantries.length < freePantryLimit,
        orElse: () => true,
      );
});
