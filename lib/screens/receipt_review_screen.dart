/// Review screen after scanning an NFC-e QR code: store, date, total and line
/// items; unknown items are identified once (stored as an alias) and the
/// receipt is imported into a pantry.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/models/receipt.dart';
import 'package:pantry_app/providers/connectivity_provider.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/off_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/providers/receipt_provider.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// Review screen for a scanned NFC-e fiscal receipt: shows the store, date,
/// total and line items; unresolved items can be identified once (stored as
/// a per-store alias); resolved items can be imported into the active pantry
/// with price + store recorded.
class ReceiptReviewScreen extends ConsumerWidget {
  /// Creates the review screen for the receipt with [chave].
  const ReceiptReviewScreen({required this.chave, super.key});

  /// The 44-digit access key of the receipt.
  final String chave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final receipt = ref.watch(receiptProvider(chave)).value;
    final items = ref.watch(receiptItemsProvider(chave)).value ?? [];
    final pendingReview = items.where((i) => i.needsReview).length;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.receiptReviewTitle)),
      body: receipt == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (receipt.status == 'pending_fetch') ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.cloud_off_outlined),
                      title: Text(l10n.receiptFetchPending),
                      trailing: TextButton(
                        onPressed: () async {
                          await ref.read(flushPendingReceiptsProvider)();
                          ref
                            ..invalidate(receiptProvider(chave))
                            ..invalidate(receiptItemsProvider(chave));
                        },
                        child: Text(l10n.retryNow),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ListTile(
                  leading: const Icon(Icons.store_outlined),
                  title: Text(receipt.storeName ?? receipt.storeCnpj ?? '-'),
                  subtitle: Text(_storeSubtitle(receipt)),
                  trailing: receipt.total != null
                      ? Text(
                          receipt.total!.toStringAsFixed(2),
                          style: Theme.of(context).textTheme.titleMedium,
                        )
                      : null,
                ),
                const Divider(),
                ...items.map(
                  (item) => ListTile(
                    leading: Icon(
                      item.needsReview
                          ? Icons.help_outline
                          : Icons.check_circle_outline,
                      color: item.needsReview
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(item.description),
                    subtitle: Text(
                      '${item.quantity} ${item.unit ?? ''}'
                      ' · ${item.unitPrice?.toStringAsFixed(2) ?? '-'}',
                    ),
                    trailing: item.needsReview
                        ? TextButton(
                            onPressed: () => _identify(context, ref, item.id!),
                            child: Text(l10n.identifyProduct),
                          )
                        : Text(item.resolvedBarcode ?? ''),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: pendingReview > 0 || receipt.status != 'fetched'
                      ? null
                      : () => _import(context, ref, pendingReview),
                  icon: const Icon(Icons.playlist_add),
                  label: Text(
                    l10n.addItemsToPantry(items.length - pendingReview),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _identify(
    BuildContext context,
    WidgetRef ref,
    int itemId,
  ) async {
    final l10n = AppLocalizations.of(context);
    final query = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text(l10n.unknownProductQuestion),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.searchHint),
            onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: Text(l10n.searchHint),
            ),
          ],
        );
      },
    );
    if (query == null || query.trim().isEmpty || !context.mounted) return;

    final online = await ref.read(isOnlineProvider.future);
    final repo = ref.read(productRepositoryProvider);
    final results = await repo.searchCache(query.trim());
    if (online) {
      results.addAll(await repo.searchRemote(query.trim()));
    }
    if (!context.mounted) return;
    final product = await showDialog<Product>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.identifyProduct),
        content: SizedBox(
          width: double.maxFinite,
          child: results.isEmpty
              ? Text(l10n.productNotFound)
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: results.length,
                  itemBuilder: (context, index) => ListTile(
                    title: Text(results[index].name),
                    subtitle: Text(results[index].barcode),
                    onTap: () =>
                        Navigator.of(dialogContext).pop(results[index]),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
    if (product == null || !context.mounted) return;
    final db = await ref.read(databaseProvider.future);
    await ref
        .read(receiptImportServiceProvider)
        .resolveItem(db, itemId, product.barcode);
    ref.invalidate(receiptItemsProvider(chave));
    if (context.mounted) SnackbarHelper.show(context, l10n.aliasSaved);
  }

  Future<void> _import(BuildContext context, WidgetRef ref, int pending) async {
    final l10n = AppLocalizations.of(context);
    final db = await ref.read(databaseProvider.future);
    final inventoryId = ref.read(activeInventoryProvider);
    final count = await ref
        .read(receiptImportServiceProvider)
        .importToInventory(db, chave, inventoryId);
    ref
      ..invalidate(receiptProvider(chave))
      ..invalidate(receiptItemsProvider(chave));
    if (!context.mounted) return;
    SnackbarHelper.showWithAction(
      context,
      l10n.itemsAdded(count),
      actionLabel: l10n.undo,
      onAction: () async {
        final db = await ref.read(databaseProvider.future);
        await ref.read(receiptImportServiceProvider).undoImport(db, chave);
        ref
          ..invalidate(receiptProvider(chave))
          ..invalidate(receiptItemsProvider(chave));
      },
    );
  }
}

String _storeSubtitle(Receipt receipt) {
  final emittedAt = receipt.emittedAt;
  if (emittedAt == null) return receipt.uf;
  final date = DateTime.fromMillisecondsSinceEpoch(
    emittedAt,
  ).toIso8601String().split('T').first;
  return '${receipt.uf} · $date';
}
