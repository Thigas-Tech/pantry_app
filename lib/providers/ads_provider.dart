/// Riverpod providers for ads: UMP consent state (requested once per launch),
/// the ads gateway, and banner visibility (consent granted and user is not
/// Pro).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/services/ad_service.dart';
import 'package:pantry_app/services/consent_service.dart';
import 'package:pantry_app/utils/logger.dart';

/// The consent gateway (fakeable in tests).
final consentGatewayProvider = Provider<ConsentGateway>(
  (ref) => MethodChannelConsentGateway(),
);

/// The ads gateway (fakeable in tests).
final adGatewayProvider = Provider<AdGateway>((ref) => MobileAdsGateway());

/// Consent state for ads, requested once per app launch before any ad load.
final adsConsentProvider = FutureProvider<AdsConsentState>((ref) async {
  final gateway = ref.watch(consentGatewayProvider);
  try {
    return await gateway.requestUpdate();
  } on Exception catch (error, stackTrace) {
    // Consent failure must never block the app: default to not showing ads.
    logWarning(
      'Consent update failed: $error',
      tag: 'ads',
      error: error,
      stackTrace: stackTrace,
    );
    return AdsConsentState.unknown;
  }
});

/// Boots the ads SDK after consent is resolved. Runs once per launch.
final adsBootProvider = FutureProvider<bool>((ref) async {
  final consent = await ref.watch(adsConsentProvider.future);
  if (consent == AdsConsentState.required ||
      consent == AdsConsentState.unknown) {
    return false;
  }
  try {
    final consentGateway = ref.watch(consentGatewayProvider);
    final canRequest = await consentGateway.canRequestAds();
    if (!canRequest) return false;
    final adGateway = ref.watch(adGatewayProvider);
    await adGateway.initialize();
    return true;
  } on Exception catch (error, stackTrace) {
    logWarning(
      'Ads boot failed: $error',
      tag: 'ads',
      error: error,
      stackTrace: stackTrace,
    );
    return false;
  }
});

/// Whether a banner should be shown: consent allows ads, the user is not
/// Pro, and the ads SDK booted successfully.
final showAdsProvider = Provider<bool>((ref) {
  if (ref.watch(isProProvider)) return false;
  final booted = ref.watch(adsBootProvider).value ?? false;
  final consent = ref.watch(adsConsentProvider).value;
  return booted &&
      (consent == AdsConsentState.obtained ||
          consent == AdsConsentState.notRequired);
});

/// Re-opens the consent form (settings "ad preferences" tile).
final reopenConsentFormProvider = FutureProvider<AdsConsentState>((ref) async {
  final gateway = ref.watch(consentGatewayProvider);
  return gateway.showFormIfRequired();
});
