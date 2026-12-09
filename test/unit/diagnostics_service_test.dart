/// Unit tests for the diagnostics bundle: allowlist-only content, size caps and
/// redaction.
library;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/services/diagnostics_service.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockAndroidInfo extends Mock implements AndroidDeviceInfo {}

class _MockBuildVersion extends Mock implements AndroidBuildVersion {}

void main() {
  setUpAll(sqfliteFfiInit);
  setUp(clearLogState);
  tearDown(clearLogState);

  AndroidDeviceInfo fakeAndroidInfo() {
    final version = _MockBuildVersion();
    when(() => version.release).thenReturn('15');
    when(() => version.sdkInt).thenReturn(35);
    final info = _MockAndroidInfo();
    when(() => info.version).thenReturn(version);
    when(() => info.manufacturer).thenReturn('Google');
    when(() => info.model).thenReturn('Pixel 8');
    when(() => info.brand).thenReturn('google');
    when(() => info.isPhysicalDevice).thenReturn(true);
    return info;
  }

  PackageInfo fakePackageInfo() => PackageInfo(
    appName: 'Pantry App',
    packageName: 'com.thigas.pantry_app',
    version: '1.0.0',
    buildNumber: '101',
  );

  test(
    'bundle contains only allowlisted sections: app, os, device, db, logs',
    () async {
      final helper = DatabaseHelper(
        databaseFactory: databaseFactoryFfi,
        inMemory: true,
      );
      addTearDown(helper.close);
      final db = await helper.database;

      logInfo('test log line', tag: 'test');
      addBreadcrumb('nav:push home');

      const service = DiagnosticsService();
      final bundle = await service.buildBundle(
        packageInfo: fakePackageInfo(),
        androidInfo: fakeAndroidInfo(),
        database: db,
        logFileTail: ['{"message":"file line"}'],
      );

      expect(bundle, contains('## App'));
      expect(bundle, contains('version: 1.0.0 (101)'));
      expect(bundle, contains('package: com.thigas.pantry_app'));
      expect(bundle, contains('Android 15 (API 35)'));
      expect(bundle, contains('Google Pixel 8 (google)'));
      expect(bundle, contains('## Database'));
      expect(bundle, contains('schema version: 5'));
      expect(bundle, contains('inventory: 0'));
      expect(bundle, contains('test log line'));
      expect(bundle, contains('nav:push home'));
      expect(bundle, contains('file line'));
      // Never identifiers or secrets, even if present in the sources.
      expect(bundle, isNot(contains('imei')));
      expect(bundle, isNot(contains('serial')));
    },
  );

  test('bundle redacts PII that slipped into a log line', () async {
    const service = DiagnosticsService();
    logError('report from user@mail.com cpf 123.456.789-09', tag: 'test');
    final bundle = await service.buildBundle();
    expect(bundle, isNot(contains('user@mail.com')));
    expect(bundle, isNot(contains('123.456.789-09')));
    expect(bundle, contains('[REDACTED]'));
  });

  test('bundle is truncated to maxBundleBytes', () async {
    const service = DiagnosticsService(maxBundleBytes: 300);
    for (var i = 0; i < 50; i++) {
      logInfo('log line $i with some content to fill the bundle quickly');
    }
    final bundle = await service.buildBundle(
      packageInfo: fakePackageInfo(),
      androidInfo: fakeAndroidInfo(),
    );
    expect(bundle.length, lessThanOrEqualTo(300 + '[truncated]'.length + 1));
  });

  test('works without platform info or database', () async {
    const service = DiagnosticsService();
    logInfo('only a log line', tag: 'test');
    final bundle = await service.buildBundle();
    expect(bundle, contains('## Recent logs'));
    expect(bundle, contains('only a log line'));
    expect(bundle, isNot(contains('## OS')));
  });
}
