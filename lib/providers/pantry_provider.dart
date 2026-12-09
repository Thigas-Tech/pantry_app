/// Riverpod providers for pantries (inventories): list, active-pantry selection
/// and create/rename/delete with the free-tier limit.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/inventories_dao.dart';
import 'package:pantry_app/models/pantry.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';

/// Provides the [InventoriesDao].
final inventoriesDaoProvider = Provider<InventoriesDao>(
  (ref) => const InventoriesDao(),
);

/// Lists all pantries. Invalidate to reload after changes.
final pantriesProvider = FutureProvider<List<Pantry>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return ref.watch(inventoriesDaoProvider).listAll(db);
});

/// The id of the currently active pantry, persisted across launches.
/// Defaults to the first pantry (id 1) on first launch.
final activeInventoryProvider = NotifierProvider<ActiveInventoryNotifier, int>(
  ActiveInventoryNotifier.new,
);

/// Notifier backing [activeInventoryProvider].
class ActiveInventoryNotifier extends Notifier<int> {
  @override
  int build() {
    _load();
    return 1;
  }

  Future<void> _load() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final stored = prefs.getInt(SettingsKeys.activeInventoryId);
    if (stored != null) {
      state = stored;
      return;
    }
    final pantries = await ref.read(pantriesProvider.future);
    state = pantries.isEmpty ? 1 : pantries.first.id;
  }

  /// Sets and persists the active pantry id.
  Future<void> set(int id) async {
    state = id;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setInt(SettingsKeys.activeInventoryId, id);
  }
}
