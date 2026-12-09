/// Paywall screen listing the purchasable Pro products with localized prices;
/// starts the Play Billing flow and shows the active state when the user is
/// already Pro.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/pro_products_provider.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// Paywall screen for Pantry Pro: lists the purchasable Pro products with
/// their localized prices and starts the Play Billing purchase flow.
///
/// When the user already has Pro (or a restored purchase arrives), the
/// screen shows the active state instead of the buy buttons.
class ProScreen extends ConsumerWidget {
  /// Creates the Pro screen.
  const ProScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isPro = ref.watch(isProProvider);
    final products = ref.watch(proProductsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.proTitle)),
      body: products.when(
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.proIntro, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 8),
            for (final feature in [
              l10n.proFeatureUnlimitedPantries,
              l10n.proFeatureMetrics,
              l10n.proFeatureBackup,
              l10n.proFeatureSupport,
            ])
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(feature),
                contentPadding: EdgeInsets.zero,
              ),
            const SizedBox(height: 16),
            if (isPro)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: Text(l10n.proActiveTitle),
                  subtitle: Text(l10n.proActiveSubtitle),
                ),
              )
            else if (items.isEmpty)
              Text(l10n.proProductsUnavailable)
            else
              for (final product in items)
                Card(
                  child: ListTile(
                    title: Text(product.title),
                    subtitle: Text(product.description),
                    trailing: FilledButton(
                      onPressed: () async {
                        final gateway = ref.read(purchaseGatewayProvider);
                        final started = await gateway.buyNonConsumable(
                          product.id,
                        );
                        if (!started && context.mounted) {
                          SnackbarHelper.show(context, l10n.proPurchaseFailed);
                        }
                      },
                      child: Text(product.price),
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () async {
                final ok = await ref
                    .read(entitlementProvider.notifier)
                    .restore();
                if (context.mounted) {
                  SnackbarHelper.show(
                    context,
                    ok ? l10n.proRestoreDone : l10n.proRestoreUnavailable,
                  );
                }
              },
              child: Text(l10n.proRestore),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.proProductsUnavailable)),
      ),
    );
  }
}
