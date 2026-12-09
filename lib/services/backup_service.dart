/// Pro local backup: exports a zip with the SQLite database (WAL-checkpointed)
/// and every cached WebP product image; import validates and replaces both,
/// keeping the previous database as .preimport.
library;

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local backup (Pro feature): a zip containing the SQLite database file
/// (after a WAL checkpoint) and every cached product image (WebP).
///
/// Import replaces the database file and the image cache; the previous
/// database is kept as `<db>.preimport` until the next successful import.
class BackupService {
  /// Creates the service.
  const BackupService();

  /// Name of the database file inside the zip.
  static const dbEntryName = 'pantry.db';

  /// Prefix of the image entries inside the zip.
  static const imagesPrefix = 'product_images/';

  /// Exports [db] (already open, at [dbPath]) plus [imagesDir] into a zip
  /// file inside [targetDir]. Returns the created file.
  Future<File> exportBackup({
    required Database db,
    required String dbPath,
    required Directory imagesDir,
    required Directory targetDir,
  }) async {
    // Fold the WAL into the main file so the copy is self-contained.
    await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    final archive = Archive();
    final dbBytes = File(dbPath).readAsBytesSync();
    archive.addFile(ArchiveFile(dbEntryName, dbBytes.length, dbBytes));
    if (imagesDir.existsSync()) {
      await for (final entity in imagesDir.list(recursive: true)) {
        if (entity is! File) continue;
        final bytes = entity.readAsBytesSync();
        final name = '$imagesPrefix${p.basename(entity.path)}';
        archive.addFile(ArchiveFile(name, bytes.length, bytes));
      }
    }
    final zipBytes = ZipEncoder().encode(archive);
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File(p.join(targetDir.path, 'pantry-backup-$stamp.zip'))
      ..writeAsBytesSync(zipBytes);
    logInfo('Backup exported: ${file.path} (${zipBytes.length} bytes)');
    return file;
  }

  /// Imports a backup zip: replaces the database file at [dbPath] (the
  /// caller must have closed the open [Database] first) and the image
  /// cache at [imagesDir]. Throws [FormatException] on invalid zips.
  Future<void> importBackup({
    required File zipFile,
    required String dbPath,
    required Directory imagesDir,
  }) async {
    final bytes = zipFile.readAsBytesSync();
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on ArchiveException catch (e) {
      throw FormatException('Invalid backup zip: $e');
    }
    final dbEntry = archive.files.firstWhere(
      (f) => f.name == dbEntryName,
      orElse: () => throw const FormatException('Backup has no database entry'),
    );
    final imageEntries = archive.files
        .where((f) => f.name.startsWith(imagesPrefix))
        .toList();

    // Keep the previous database until the new one is in place.
    final dbFile = File(dbPath);
    if (dbFile.existsSync()) {
      await dbFile.copy('$dbPath.preimport');
    }
    dbFile.writeAsBytesSync(dbEntry.content as List<int>);

    if (imagesDir.existsSync()) imagesDir.deleteSync(recursive: true);
    await imagesDir.create(recursive: true);
    for (final entry in imageEntries) {
      File(
        p.join(imagesDir.path, p.basename(entry.name)),
      ).writeAsBytesSync(entry.content as List<int>);
    }
    logInfo('Backup imported: ${imageEntries.length} images restored');
  }
}
