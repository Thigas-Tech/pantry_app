/// Screen to list, create, rename, delete and switch pantries; enforces the
/// free-tier pantry limit with a Pro upsell.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/screens/pro_screen.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// Screen to list, create, rename, delete and switch between pantries.
class ManageInventoriesScreen extends ConsumerWidget {
  /// Creates the manage-pantries screen.
  const ManageInventoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pantriesAsync = ref.watch(pantriesProvider);
    final activeId = ref.watch(activeInventoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.managePantries)),
      body: pantriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (pantries) => ListView.builder(
          itemCount: pantries.length + 1,
          itemBuilder: (context, index) {
            if (index == pantries.length) {
              final canCreate = ref.watch(canCreatePantryProvider);
              return ListTile(
                leading: const Icon(Icons.add),
                title: Text(l10n.createPantry),
                onTap: () => canCreate
                    ? _create(context, ref)
                    : _showLimitDialog(context, ref),
              );
            }
            final pantry = pantries[index];
            return ListTile(
              leading: RadioGroup<int>(
                groupValue: activeId,
                onChanged: (v) {
                  if (v != null) {
                    ref.read(activeInventoryProvider.notifier).set(v);
                  }
                },
                child: Radio<int>(value: pantry.id),
              ),
              title: Text(pantry.name),
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'rename') {
                    _rename(context, ref, pantry.id, pantry.name);
                  } else if (v == 'delete') {
                    _delete(context, ref, pantry.id);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text(l10n.renamePantry),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(l10n.deletePantry),
                  ),
                ],
              ),
              onTap: () =>
                  ref.read(activeInventoryProvider.notifier).set(pantry.id),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showLimitDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.pantryLimitReached),
        content: Text(l10n.pantryLimitReachedBody(freePantryLimit)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProScreen()),
              );
            },
            child: Text(l10n.viewPro),
          ),
        ],
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final name = await _promptName(context, l10n.createPantry, l10n.pantryName);
    if (name == null || name.trim().isEmpty) return;
    final db = await ref.read(databaseProvider.future);
    final id = await ref.read(inventoriesDaoProvider).create(db, name.trim());
    await ref.read(activeInventoryProvider.notifier).set(id);
    ref.invalidate(pantriesProvider);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    int id,
    String current,
  ) async {
    final l10n = AppLocalizations.of(context);
    final name = await _promptName(
      context,
      l10n.renamePantry,
      l10n.pantryName,
      initial: current,
    );
    if (name == null || name.trim().isEmpty) return;
    final db = await ref.read(databaseProvider.future);
    await ref.read(inventoriesDaoProvider).rename(db, id, name.trim());
    ref.invalidate(pantriesProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, int id) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deletePantry),
        content: Text(l10n.deletePantryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final db = await ref.read(databaseProvider.future);
    await ref.read(inventoriesDaoProvider).delete(db, id);
    final pantries = await ref.read(inventoriesDaoProvider).listAll(db);
    final active = ref.read(activeInventoryProvider);
    if (active == id) {
      await ref
          .read(activeInventoryProvider.notifier)
          .set(pantries.isEmpty ? 1 : pantries.first.id);
    }
    ref.invalidate(pantriesProvider);
    if (context.mounted) SnackbarHelper.show(context, l10n.deletePantry);
  }

  Future<String?> _promptName(
    BuildContext context,
    String title,
    String label, {
    String? initial,
  }) async {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(AppLocalizations.of(context).confirm),
          ),
        ],
      ),
    );
  }
}
