/// Home tab: the active pantry's items grouped by expiry status (expired,
/// expiring soon, ok), with scan and manual-add actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/inventory_entry.dart';
import 'package:pantry_app/providers/inventory_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/screens/manage_inventories_screen.dart';
import 'package:pantry_app/screens/product_detail_screen.dart';
import 'package:pantry_app/utils/date_helpers.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';
import 'package:pantry_app/widgets/empty_pantry.dart';
import 'package:pantry_app/widgets/inventory_card.dart';

/// Home screen: the active pantry's items grouped by expiry status.
class HomeScreen extends ConsumerWidget {
  /// Creates the home screen.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entriesAsync = ref.watch(inventoryListProvider);
    final pantriesAsync = ref.watch(pantriesProvider);
    final activeId = ref.watch(activeInventoryProvider);
    final activePantry = pantriesAsync.value
        ?.where((p) => p.id == activeId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(activePantry?.name ?? l10n.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: l10n.managePantries,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ManageInventoriesScreen(),
              ),
            ),
          ),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (entries) {
          if (entries.isEmpty) return const EmptyPantry();
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(inventoryListProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return Dismissible(
                  key: ValueKey(entry.item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Theme.of(context).colorScheme.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => _delete(context, ref, entry),
                  child: InventoryCard(
                    entry: entry,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProductDetailScreen(entry: entry),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    InventoryEntry entry,
  ) async {
    final l10n = AppLocalizations.of(context);
    final deleted = await deleteInventoryItem(ref, entry.item.id);
    if (!context.mounted || deleted == null) return;
    SnackbarHelper.showWithAction(
      context,
      l10n.itemDeleted,
      actionLabel: l10n.undo,
      onAction: () => restoreInventoryItem(ref, deleted),
    );
  }
}

/// Groups entries by expiry status for section headers.
class ExpiryGroup {
  /// Creates a group with a localized [label] and its [entries].
  const ExpiryGroup(this.label, this.entries);

  /// Localized section label.
  final String label;

  /// Entries in this group.
  final List<InventoryEntry> entries;
}

/// Splits [entries] into expired / expiring soon / good groups.
List<ExpiryGroup> groupByExpiry(
  List<InventoryEntry> entries,
  AppLocalizations l10n, {
  int soonDays = 3,
}) {
  final expired = <InventoryEntry>[];
  final soon = <InventoryEntry>[];
  final good = <InventoryEntry>[];
  for (final e in entries) {
    final d = parseExpiryDate(e.item.expiryDate);
    if (isExpired(d)) {
      expired.add(e);
    } else if (isExpiringSoon(d, days: soonDays)) {
      soon.add(e);
    } else {
      good.add(e);
    }
  }
  return [
    if (expired.isNotEmpty) ExpiryGroup(l10n.expired, expired),
    if (soon.isNotEmpty) ExpiryGroup(l10n.expiringSoon, soon),
    if (good.isNotEmpty) ExpiryGroup(l10n.good, good),
  ];
}
