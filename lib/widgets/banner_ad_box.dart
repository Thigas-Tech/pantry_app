/// Bottom banner-ad slot rendered above the navigation bar when ads are enabled
/// (consent granted and not Pro); renders nothing otherwise.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/providers/ads_provider.dart';
import 'package:pantry_app/services/ad_service.dart';

/// Bottom banner ad shown above the navigation bar when ads are enabled
/// (consent granted + not Pro). Renders nothing when ads are off.
class BannerAdBox extends ConsumerStatefulWidget {
  /// Creates the banner ad box.
  const BannerAdBox({super.key});

  @override
  ConsumerState<BannerAdBox> createState() => _BannerAdBoxState();
}

class _BannerAdBoxState extends ConsumerState<BannerAdBox> {
  BannerAdHandle? _handle;
  bool _loading = false;

  @override
  void dispose() {
    unawaited(_handle?.dispose());
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading || _handle != null) return;
    _loading = true;
    final gateway = ref.read(adGatewayProvider);
    _handle = await gateway.loadBanner(bannerAdUnitId());
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final show = ref.watch(showAdsProvider);
    if (!show) return const SizedBox.shrink();
    if (_handle == null && !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
    final handle = _handle;
    if (handle == null) return const SizedBox.shrink();
    // ignore: avoid_dynamic_calls — the handle exposes the SDK AdWidget.
    return SizedBox(height: 50, child: handle.widget as Widget);
  }
}
