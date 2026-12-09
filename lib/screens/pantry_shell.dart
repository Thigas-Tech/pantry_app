/// Navigation shell with the bottom navigation bar (Home, Shopping, Scan, Data,
/// Settings), the banner-ad slot, the what's-new sheet on update and the
/// pending-receipt retry wiring.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/ads_provider.dart';
import 'package:pantry_app/providers/changelog_provider.dart';
import 'package:pantry_app/providers/connectivity_provider.dart';
import 'package:pantry_app/providers/feedback_provider.dart';
import 'package:pantry_app/providers/receipt_provider.dart';
import 'package:pantry_app/providers/shopping_list_provider.dart';
import 'package:pantry_app/screens/home_screen.dart';
import 'package:pantry_app/screens/metrics_screen.dart';
import 'package:pantry_app/screens/scanner_screen.dart';
import 'package:pantry_app/screens/settings_screen.dart';
import 'package:pantry_app/screens/shopping_list_screen.dart';
import 'package:pantry_app/widgets/banner_ad_box.dart';
import 'package:pantry_app/widgets/whats_new_sheet.dart';

/// The main navigation shell with a bottom navigation bar:
/// Pantry, Scan, Shopping and Settings.
class PantryShell extends ConsumerStatefulWidget {
  /// Creates the shell.
  const PantryShell({super.key});

  @override
  ConsumerState<PantryShell> createState() => _PantryShellState();
}

class _PantryShellState extends ConsumerState<PantryShell> {
  int _index = 0;
  bool _changelogChecked = false;

  @override
  void initState() {
    super.initState();
    // Show the "what's new" sheet once per app version, after the first frame,
    // and flush the offline feedback queue on startup.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowChangelog();
      unawaited(_flushQueues());
      // Boot ads after consent resolution (no-op when consent is missing).
      unawaited(ref.read(adsBootProvider.future));
    });
  }

  Future<void> _flushFeedbackQueue() async {
    if (!mounted) return;
    await ref.read(flushFeedbackQueueProvider)();
  }

  /// Flushes the offline feedback queue and pending NFC-e receipt fetches.
  Future<void> _flushQueues() async {
    if (!mounted) return;
    await _flushFeedbackQueue();
    if (!mounted) return;
    await ref.read(flushPendingReceiptsProvider)();
  }

  Future<void> _maybeShowChangelog() async {
    if (_changelogChecked || !mounted) return;
    _changelogChecked = true;
    final entries = await ref.read(unseenChangelogProvider.future);
    if (entries.isNotEmpty && mounted) {
      await WhatsNewSheet.show(context, entries: entries);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Flush the offline queues (feedback + NFC-e receipts) whenever
    // connectivity comes back.
    ref.listen(connectivityProvider, (previous, next) {
      if (next.value ?? false) unawaited(_flushQueues());
    });
    final l10n = AppLocalizations.of(context);
    final badge = ref.watch(shoppingBadgeProvider).value ?? 0;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          ScannerScreen(),
          ShoppingListScreen(),
          MetricsScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BannerAdBox(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: l10n.homeTab,
              ),
              NavigationDestination(
                icon: const Icon(Icons.qr_code_scanner_outlined),
                selectedIcon: const Icon(Icons.qr_code_scanner),
                label: l10n.scanTab,
              ),
              NavigationDestination(
                icon: badge > 0
                    ? Badge(
                        label: Text('$badge'),
                        child: const Icon(Icons.shopping_cart_outlined),
                      )
                    : const Icon(Icons.shopping_cart_outlined),
                selectedIcon: badge > 0
                    ? Badge(
                        label: Text('$badge'),
                        child: const Icon(Icons.shopping_cart),
                      )
                    : const Icon(Icons.shopping_cart),
                label: l10n.shoppingTab,
              ),
              NavigationDestination(
                icon: const Icon(Icons.bar_chart_outlined),
                selectedIcon: const Icon(Icons.bar_chart),
                label: l10n.dataTab,
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings),
                label: l10n.settingsTab,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
