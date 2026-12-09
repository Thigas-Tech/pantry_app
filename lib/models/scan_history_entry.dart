/// A recently scanned barcode kept on-device for quick re-access (last 50).
library;

/// A recently scanned barcode kept on the device for quick re-access.
class ScanHistoryEntry {
  /// Creates a scan history entry.
  const ScanHistoryEntry({required this.barcode, required this.scannedAt});

  /// Creates an entry from a SQLite row.
  factory ScanHistoryEntry.fromMap(Map<String, Object?> map) =>
      ScanHistoryEntry(
        barcode: map['barcode']! as String,
        scannedAt: map['scanned_at']! as int,
      );

  /// The scanned barcode.
  final String barcode;

  /// Unix epoch milliseconds of when the barcode was scanned.
  final int scannedAt;
}
