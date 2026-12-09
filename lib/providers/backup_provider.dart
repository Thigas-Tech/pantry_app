/// Riverpod providers for the Pro local backup feature: export/import of a zip
/// containing the SQLite database and the cached WebP images, including the
/// file-picker and share-sheet glue.
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/services/backup_service.dart';
import 'package:pantry_app/services/product_image_cache.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// The backup service.
final backupServiceProvider = Provider<BackupService>(
  (ref) => const BackupService(),
);

/// Result of a backup operation, for snackbar feedback.
sealed class BackupResult {
  /// Creates a result.
  const BackupResult();

  /// Export succeeded; [path] is the zip file.
  const factory BackupResult.exported(String path) = BackupExported;

  /// Import succeeded.
  const factory BackupResult.imported() = BackupImported;

  /// The operation failed; [message] is user-safe (already localized).
  const factory BackupResult.failed(String message) = BackupFailed;
}

/// Exported backup zip path.
class BackupExported extends BackupResult {
  /// Creates the result.
  const BackupExported(this.path);

  /// Zip file path.
  final String path;
}

/// Import done.
class BackupImported extends BackupResult {
  /// Creates the result.
  const BackupImported();
}

/// Failed.
class BackupFailed extends BackupResult {
  /// Creates the result.
  const BackupFailed(this.message);

  /// User-safe failure message.
  final String message;
}

/// Exports a backup zip and shares it. Returns the result for the snackbar.
final exportBackupProvider = FutureProvider<BackupResult>((ref) async {
  final db = await ref.read(databaseProvider.future);
  final helper = ref.read(databaseHelperProvider);
  final dbPath = await helper.resolveDatabasePath();
  final imagesDir = Directory(
    p.join((await getTemporaryDirectory()).path, ProductImageCache.dirName),
  );
  final docs = await getApplicationDocumentsDirectory();
  final file = await ref
      .read(backupServiceProvider)
      .exportBackup(
        db: db,
        dbPath: dbPath,
        imagesDir: imagesDir,
        targetDir: docs,
      );
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  return BackupResult.exported(file.path);
});

/// Lets the user pick a backup zip and imports it. The database is closed
/// before replacing the file; the caller must restart the DB afterwards.
final importBackupProvider = FutureProvider<BackupResult>((ref) async {
  final picked = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['zip'],
  );
  if (picked == null || picked.files.single.path == null) {
    return const BackupImported(); // user cancelled: no-op, no error
  }
  try {
    final helper = ref.read(databaseHelperProvider);
    final dbPath = await helper.resolveDatabasePath();
    final imagesDir = Directory(
      p.join((await getTemporaryDirectory()).path, ProductImageCache.dirName),
    );
    await helper.close();
    await ref
        .read(backupServiceProvider)
        .importBackup(
          zipFile: File(picked.files.single.path!),
          dbPath: dbPath,
          imagesDir: imagesDir,
        );
    // Reopen so the rest of the app sees the restored data.
    await helper.database;
    ref.invalidate(databaseProvider);
    return const BackupImported();
  } on FormatException catch (e) {
    logWarning('Backup import failed: $e', tag: 'backup');
    return BackupResult.failed(e.message);
  } on Exception catch (e, st) {
    logWarning(
      'Backup import failed: $e',
      tag: 'backup',
      error: e,
      stackTrace: st,
    );
    return BackupResult.failed(e.toString());
  }
});

/// Whether backup tiles are available (Pro only).
final backupAvailableProvider = Provider<bool>(
  (ref) => ref.watch(isProProvider),
);
