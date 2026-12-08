import 'package:pantry_app/services/ad_service.dart';
import 'package:pantry_app/services/consent_service.dart';

/// Fake [ConsentGateway] with a controllable state.
class FakeConsentGateway implements ConsentGateway {
  /// Creates the fake.
  FakeConsentGateway({
    this.state = AdsConsentState.obtained,
    this.canRequest = true,
  });

  /// State returned by [requestUpdate] / [showFormIfRequired].
  AdsConsentState state;

  /// Value returned by [canRequestAds].
  bool canRequest;

  /// How many times [reset] was called.
  int resetCalls = 0;

  @override
  Future<AdsConsentState> requestUpdate() async => state;

  @override
  Future<AdsConsentState> showFormIfRequired() async => state;

  @override
  Future<bool> canRequestAds() async => canRequest;

  @override
  Future<void> reset() async {
    resetCalls++;
  }
}

/// Fake [AdGateway] that never loads real ads.
class FakeAdGateway implements AdGateway {
  /// Creates the fake.
  FakeAdGateway({this.initialized = false});

  /// Whether [initialize] was already called.
  bool initialized;

  /// How many banners were requested.
  int bannerLoads = 0;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<BannerAdHandle?> loadBanner(String adUnitId) async {
    bannerLoads++;
    return null;
  }
}
