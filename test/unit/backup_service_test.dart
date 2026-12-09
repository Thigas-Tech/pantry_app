/// Unit tests for the Pro backup service: zip export/import roundtrip of the
/// database and WebP images (sqflite_common_ffi + fake PathProvider).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/services/backup_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getTemporaryPath() async => p.join(root, 'tmp');

  @override
  Future<String?> getApplicationDocumentsPath() async => p.join(root, 'docs');

  @override
  Future<String?> getDownloadsPath() async => p.join(root, 'downloads');
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory root;
  late String dbPath;
  late Directory imagesDir;
  late DatabaseHelper helper;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('backup_test');
    PathProviderPlatform.instance = _FakePathProvider(root.path);
    await Directory(p.join(root.path, 'tmp')).create(recursive: true);
    dbPath = p.join(root.path, 'pantry.db');
    imagesDir = Directory(p.join(root.path, 'tmp', 'product_images'));
    helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
  });

  tearDown(() async {
    await helper.close();
    root.deleteSync(recursive: true);
  });

  test('export then import restores db rows and images', () async {
    final db = await helper.database;
    await db.insert('products', {
      'barcode': '999',
      'name': 'Backup product',
      'source': 'manual',
    });
    await imagesDir.create(recursive: true);
    File(p.join(imagesDir.path, '999.webp')).writeAsBytesSync([1, 2, 3]);

    const service = BackupService();
    final docs = Directory(p.join(root.path, 'docs'));
    await docs.create(recursive: true);
    final zip = await service.exportBackup(
      db: db,
      dbPath: dbPath,
      imagesDir: imagesDir,
      targetDir: docs,
    );
    expect(zip.existsSync(), isTrue);
    expect(zip.path, endsWith('.zip'));

    // Wipe and import.
    await helper.close();
    File(dbPath).deleteSync();
    imagesDir.deleteSync(recursive: true);
    await service.importBackup(
      zipFile: zip,
      dbPath: dbPath,
      imagesDir: imagesDir,
    );
    expect(File(dbPath).existsSync(), isTrue);
    expect(File(p.join(imagesDir.path, '999.webp')).existsSync(), isTrue);
    final db2 = await helper.database;
    final rows = await db2.query(
      'products',
      where: 'barcode = ?',
      whereArgs: ['999'],
    );
    expect(rows.single['name'], 'Backup product');
  });

  test('import rejects a zip without the database entry', () async {
    const service = BackupService();
    final badZip = File(p.join(root.path, 'bad.zip'))
      ..writeAsBytesSync([1, 2, 3, 4]);
    expect(
      () => service.importBackup(
        zipFile: badZip,
        dbPath: dbPath,
        imagesDir: imagesDir,
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
