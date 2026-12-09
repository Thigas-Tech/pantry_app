/// Riverpod provider for the recent scan history (last 50 barcodes).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/scan_history_dao.dart';
import 'package:pantry_app/models/scan_history_entry.dart';
import 'package:pantry_app/providers/database_provider.dart';

/// Provides the [ScanHistoryDao].
final scanHistoryDaoProvider = Provider<ScanHistoryDao>(
  (ref) => const ScanHistoryDao(),
);

/// Lists the most recently scanned barcodes. Invalidate after each scan.
final scanHistoryProvider = FutureProvider<List<ScanHistoryEntry>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return ref.watch(scanHistoryDaoProvider).listRecent(db);
});

/// Records a scanned barcode in the history.
Future<void> recordScan(WidgetRef ref, String barcode) async {
  final db = await ref.read(databaseProvider.future);
  await ref.read(scanHistoryDaoProvider).record(db, barcode);
  ref.invalidate(scanHistoryProvider);
}
