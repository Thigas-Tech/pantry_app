/// Abstraction over the UMP consent flow (native MethodChannel on Android) so
/// tests can fake it; maps the SDK result to a simple consent state checked
/// before any ad load.
library;

import 'package:flutter/services.dart';

/// Consent state for personalized ads, independent of the UMP SDK enums so
/// tests can fake the gateway.
enum AdsConsentState {
  /// Unknown / not yet requested.
  unknown,

  /// Consent is required and not yet obtained — ads must not load.
  required,

  /// Consent not required (e.g. region without personalized-ads rules).
  notRequired,

  /// Consent obtained — ads may load (non-personalized if declined).
  obtained,
}

/// Abstraction over the UMP/CMP consent flow so tests can fake it.
abstract class ConsentGateway {
  /// Requests a consent-info update and returns the resulting state.
  Future<AdsConsentState> requestUpdate();

  /// Shows the consent form when required; returns the resulting state.
  Future<AdsConsentState> showFormIfRequired();

  /// Whether ads may be requested at all right now.
  Future<bool> canRequestAds();

  /// Resets consent info.
  Future<void> reset();
}

/// [ConsentGateway] backed by a MethodChannel to the native UMP SDK
/// (`ConsentChannel.kt`), which ships inside the Google Mobile Ads SDK.
///
/// We deliberately do not depend on the `user_messaging_platform` Flutter
/// plugin: its latest release (1.3.0) has no `android.namespace` and breaks
/// under AGP 8.
class MethodChannelConsentGateway implements ConsentGateway {
  /// Creates the gateway around the `pantry_app/consent` channel.
  MethodChannelConsentGateway({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('pantry_app/consent');

  final MethodChannel _channel;

  static AdsConsentState _map(String status) => switch (status) {
    'required' => AdsConsentState.required,
    'notrequired' => AdsConsentState.notRequired,
    'obtained' => AdsConsentState.obtained,
    _ => AdsConsentState.unknown,
  };

  @override
  Future<AdsConsentState> requestUpdate() async {
    final status = await _channel.invokeMethod<String>(
      'requestConsentInfoUpdate',
    );
    return _map(status ?? 'unknown');
  }

  @override
  Future<AdsConsentState> showFormIfRequired() async {
    final status = await _channel.invokeMethod<String>(
      'showConsentFormIfRequired',
    );
    return _map(status ?? 'unknown');
  }

  @override
  Future<bool> canRequestAds() async {
    final can = await _channel.invokeMethod<bool>('canRequestAds');
    return can ?? false;
  }

  @override
  Future<void> reset() => _channel.invokeMethod<void>('reset');
}
