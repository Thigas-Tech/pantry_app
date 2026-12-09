/// Unit tests for the ads providers: consent gating and banner visibility vs.
/// Pro state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/providers/ads_provider.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/services/consent_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_ads_gateways.dart';
import '../fakes/fake_purchase_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer makeContainer({
    required FakeConsentGateway consent,
    required FakeAdGateway ads,
    bool pro = false,
  }) {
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
        consentGatewayProvider.overrideWith((ref) => consent),
        adGatewayProvider.overrideWith((ref) => ads),
        purchaseGatewayProvider.overrideWith(
          (ref) => FakePurchaseGateway(available: false),
        ),
      ],
    );
  }

  test('ads show when consent obtained, booted and not Pro', () async {
    final container = makeContainer(
      consent: FakeConsentGateway(),
      ads: FakeAdGateway(),
    );
    addTearDown(container.dispose);
    container.read(entitlementProvider.notifier);
    await container.read(adsBootProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(showAdsProvider), isTrue);
  });

  test('ads hidden when consent is required (never requested)', () async {
    final container = makeContainer(
      consent: FakeConsentGateway(state: AdsConsentState.required),
      ads: FakeAdGateway(),
    );
    addTearDown(container.dispose);
    await container.read(adsBootProvider.future);
    expect(container.read(showAdsProvider), isFalse);
  });

  test('ads hidden for Pro users even with consent', () async {
    final container = makeContainer(
      consent: FakeConsentGateway(),
      ads: FakeAdGateway(),
      pro: true,
    );
    addTearDown(container.dispose);
    container.read(entitlementProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    await container.read(adsBootProvider.future);
    expect(container.read(showAdsProvider), isFalse);
  });

  test('ads boot fails soft when the SDK throws', () async {
    final container = makeContainer(
      consent: FakeConsentGateway(canRequest: false),
      ads: FakeAdGateway(),
    );
    addTearDown(container.dispose);
    final booted = await container.read(adsBootProvider.future);
    expect(booted, isFalse);
    expect(container.read(showAdsProvider), isFalse);
  });

  test('consent update failure defaults to unknown (no ads)', () async {
    final container = makeContainer(
      consent: _ThrowingConsentGateway(),
      ads: FakeAdGateway(),
    );
    addTearDown(container.dispose);
    final consent = await container.read(adsConsentProvider.future);
    expect(consent, AdsConsentState.unknown);
    expect(container.read(showAdsProvider), isFalse);
  });
}

class _ThrowingConsentGateway extends FakeConsentGateway {
  @override
  Future<AdsConsentState> requestUpdate() async =>
      throw const FormatException('no platform channel in tests');
}
