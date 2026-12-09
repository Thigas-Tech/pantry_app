/// CRUD for the scan_history table (last 50 barcodes, most recent first).
library;

import 'package:pantry_app/models/scan_history_entry.dart';
import 'package:sqflite/sqflite.dart';

/// CRUD operations for the scan_history table (last 50 scanned barcodes).
class ScanHistoryDao {
  /// Creates the DAO.
  const ScanHistoryDao();

  /// Maximum number of barcodes kept in the history.
  static const int maxEntries = 50;

  /// Records a scan of [barcode] now, replacing any previous entry.
  Future<void> record(DatabaseExecutor db, String barcode) async {
    await db.insert('scan_history', {
      'barcode': barcode,
      'scanned_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    // Trim to the most recent [maxEntries] rows.
    await db.execute('''
      DELETE FROM scan_history WHERE barcode NOT IN (
        SELECT barcode FROM scan_history ORDER BY scanned_at DESC LIMIT $maxEntries
      )
    ''');
  }

  /// Returns the most recently scanned barcodes, newest first.
  Future<List<ScanHistoryEntry>> listRecent(DatabaseExecutor db) async {
    final rows = await db.query(
      'scan_history',
      orderBy: 'scanned_at DESC',
      limit: maxEntries,
    );
    return rows.map(ScanHistoryEntry.fromMap).toList();
  }
}
