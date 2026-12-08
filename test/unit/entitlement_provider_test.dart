import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pantry_app/models/pro_entitlement.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/services/purchase_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGateway implements PurchaseGateway {
  _FakeGateway(this.controller);

  final StreamController<PurchaseEvent> controller;
  bool available = true;
  int restoreCalls = 0;
  final completed = <String>[];

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<Set<String>> queryAvailableProductIds(Set<String> productIds) async =>
      productIds;

  @override
  Future<bool> buyNonConsumable(String productId) async => true;

  @override
  Stream<PurchaseEvent> purchaseEvents() => controller.stream;

  @override
  Future<void> completePurchase(PurchaseEvent event) async {
    completed.add(event.productId);
  }

  @override
  Future<void> restorePurchases() async {
    restoreCalls++;
  }
}

PurchaseEvent _purchased(String productId) => PurchaseEvent(
  productId: productId,
  status: PurchaseStatus.purchased,
  verificationData: 'token-$productId',
  transactionDate: '2026-12-08T00:00:00.000Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProEntitlement codec', () {
    test('json round-trip', () {
      const e = ProEntitlement(
        productId: 'pro_lifetime',
        purchasedAt: 123,
        verificationHash: 'abc',
      );
      final decoded = ProEntitlement.fromJsonString(e.toJsonString())!;
      expect(decoded.productId, 'pro_lifetime');
      expect(decoded.purchasedAt, 123);
      expect(decoded.verificationHash, 'abc');
    });

    test('invalid input returns null', () {
      expect(ProEntitlement.fromJsonString(null), isNull);
      expect(ProEntitlement.fromJsonString(''), isNull);
      expect(ProEntitlement.fromJsonString('not json'), isNull);
      expect(ProEntitlement.fromJsonString('{"a":1}'), isNull);
    });
  });

  group('EntitlementNotifier', () {
    late StreamController<PurchaseEvent> stream;
    late _FakeGateway gateway;

    ProviderContainer makeContainer({Map<String, Object>? prefs}) {
      SharedPreferences.setMockInitialValues(
        prefs ??
            {
              SettingsKeys.entitlementPro: const ProEntitlement(
                productId: 'pro_lifetime',
                purchasedAt: 42,
                verificationHash: 'h',
              ).toJsonString(),
            },
      );
      stream = StreamController<PurchaseEvent>.broadcast();
      gateway = _FakeGateway(stream);
      return ProviderContainer(
        overrides: [
          purchaseGatewayProvider.overrideWith((ref) => gateway),
          proProductIdsProvider.overrideWith((ref) => ['pro_lifetime']),
        ],
      );
    }

    test('loads cached entitlement from SharedPreferences', () async {
      final container = makeContainer();
      addTearDown(container.dispose);
      container.read(entitlementProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(entitlementProvider)?.productId, 'pro_lifetime');
      expect(container.read(isProProvider), isTrue);
    });

    test(
      'grants Pro on purchased event, completes purchase, persists',
      () async {
        final container = makeContainer(prefs: {});
        addTearDown(container.dispose);
        container.read(entitlementProvider.notifier);
        await Future<void>.delayed(Duration.zero);
        expect(container.read(isProProvider), isFalse);

        stream.add(_purchased('pro_lifetime'));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(container.read(isProProvider), isTrue);
        expect(gateway.completed, ['pro_lifetime']);
        final prefs = await SharedPreferences.getInstance();
        final stored = ProEntitlement.fromJsonString(
          prefs.getString(SettingsKeys.entitlementPro),
        );
        expect(stored?.productId, 'pro_lifetime');
        // The raw token must never be persisted.
        expect(
          prefs.getString(SettingsKeys.entitlementPro),
          isNot(contains('token-')),
        );
      },
    );

    test(
      'ignores events for unknown product ids and failed statuses',
      () async {
        final container = makeContainer(prefs: {});
        addTearDown(container.dispose);
        container.read(entitlementProvider.notifier);
        await Future<void>.delayed(Duration.zero);

        stream
          ..add(_purchased('some_other_product'))
          ..add(
            const PurchaseEvent(
              productId: 'pro_lifetime',
              status: PurchaseStatus.error,
              verificationData: 'x',
              transactionDate: '',
            ),
          );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(container.read(isProProvider), isFalse);
        expect(gateway.completed, isEmpty);
      },
    );

    test('restore delegates to the gateway', () async {
      final container = makeContainer();
      addTearDown(container.dispose);
      final ok = await container.read(entitlementProvider.notifier).restore();
      expect(ok, isTrue);
      expect(gateway.restoreCalls, 1);
    });

    test('restore returns false when the store is unavailable', () async {
      final container = makeContainer();
      addTearDown(container.dispose);
      gateway.available = false;
      final ok = await container.read(entitlementProvider.notifier).restore();
      expect(ok, isFalse);
      expect(gateway.restoreCalls, 0);
    });

    test('revoke clears state and persisted value', () async {
      final container = makeContainer();
      addTearDown(container.dispose);
      container.read(entitlementProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isProProvider), isTrue);
      await container.read(entitlementProvider.notifier).revoke();
      expect(container.read(isProProvider), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SettingsKeys.entitlementPro), isNull);
    });
  });
}
