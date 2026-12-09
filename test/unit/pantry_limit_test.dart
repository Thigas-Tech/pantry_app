/// Unit tests for the free-tier pantry limit and the Pro upsell gating.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/models/pantry.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_purchase_gateway.dart';

Pantry _pantry(int id) => Pantry(id: id, name: 'P$id', createdAt: 0);

ProviderContainer _container({required int pantryCount, required bool pro}) {
  SharedPreferences.setMockInitialValues(
    pro
        ? {
            SettingsKeys.entitlementPro:
                '{"productId":"pro_lifetime","purchasedAt":1,'
                '"verificationHash":"h"}',
          }
        : {},
  );
  return ProviderContainer(
    overrides: [
      pantriesProvider.overrideWith(
        (ref) async => List.generate(pantryCount, _pantry),
      ),
      purchaseGatewayProvider.overrideWith(
        (ref) => FakePurchaseGateway(available: false),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('free tier can create a pantry below the limit', () async {
    final container = _container(pantryCount: 1, pro: false);
    addTearDown(container.dispose);
    container.read(entitlementProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    await container.read(pantriesProvider.future);
    expect(container.read(canCreatePantryProvider), isTrue);
  });

  test('free tier is blocked at the limit', () async {
    final container = _container(pantryCount: freePantryLimit, pro: false);
    addTearDown(container.dispose);
    container.read(entitlementProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    await container.read(pantriesProvider.future);
    expect(container.read(canCreatePantryProvider), isFalse);
  });

  test('Pro is never blocked', () async {
    final container = _container(pantryCount: 10, pro: true);
    addTearDown(container.dispose);
    container.read(entitlementProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    await container.read(pantriesProvider.future);
    expect(container.read(canCreatePantryProvider), isTrue);
  });

  test('grandfathered users (more than limit, no Pro) keep access', () async {
    final container = _container(pantryCount: 5, pro: false);
    addTearDown(container.dispose);
    container.read(entitlementProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    await container.read(pantriesProvider.future);
    // Existing pantries are never removed; only new creation is gated.
    expect(container.read(pantriesProvider).value, hasLength(5));
    expect(container.read(canCreatePantryProvider), isFalse);
  });
}
