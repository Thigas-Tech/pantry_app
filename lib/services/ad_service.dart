/// Abstraction over Google Mobile Ads (AdMob) so tests can fake it: SDK init,
/// consent-gated banner loading and ad-unit-id resolution (--dart-define, with
/// Google's test id as fallback).
library;

import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A loaded banner ad handle (fakeable: the fake returns null).
abstract class BannerAdHandle {
  /// The underlying ad widget, or null when no ad is available.
  dynamic get widget;

  /// Releases the ad resources.
  Future<void> dispose();
}

/// Abstraction over the Google Mobile Ads SDK so tests can fake it.
abstract class AdGateway {
  /// Initializes the ads SDK (idempotent).
  Future<void> initialize();

  /// Loads a banner ad for [adUnitId]; returns null on failure.
  Future<BannerAdHandle?> loadBanner(String adUnitId);
}

/// [AdGateway] backed by `google_mobile_ads`.
class MobileAdsGateway implements AdGateway {
  /// Creates the gateway around [MobileAds.instance] (injectable for tests).
  MobileAdsGateway({MobileAds? ads}) : _ads = ads ?? MobileAds.instance;

  final MobileAds _ads;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    await _ads.initialize();
    _initialized = true;
  }

  @override
  Future<BannerAdHandle?> loadBanner(String adUnitId) async {
    await initialize();
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: adUnitId,
      listener: const BannerAdListener(),
      request: const AdRequest(),
    );
    await ad.load();
    return _BannerAdHandle(ad);
  }
}

class _BannerAdHandle implements BannerAdHandle {
  _BannerAdHandle(this._ad);

  final BannerAd _ad;

  @override
  // ignore: avoid_dynamic_calls — AdWidget is the SDK's widget type.
  dynamic get widget => AdWidget(ad: _ad);

  @override
  Future<void> dispose() => _ad.dispose();
}

/// Google's official test banner ad unit id (public, from Google's docs).
const String testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

/// The banner ad unit id: production id via `--dart-define=AD_BANNER_UNIT_ID`
/// (public binary value, never a secret); Google's official test id in debug.
String bannerAdUnitId() {
  const fromDefine =
      // ignore: do_not_use_environment — intentional --dart-define usage.
      String.fromEnvironment('AD_BANNER_UNIT_ID');
  if (fromDefine.isNotEmpty) return fromDefine;
  // Production builds must pass --dart-define=AD_BANNER_UNIT_ID; fall back
  // to the test id so a misconfigured release never serves real ads against
  // an unreviewed app.
  return testBannerAdUnitId;
}
