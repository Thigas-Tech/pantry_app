/// Builds the redacted, allowlist-only diagnostics bundle (app version, OS,
/// device model, aggregate db counts, recent logs, breadcrumbs) that can be
/// attached to a feedback report only with explicit user opt-in.
/// Never contains identifiers, credentials or user data.
library;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pantry_app/utils/log_redactor.dart';
import 'package:pantry_app/utils/logger.dart';
import 'package:sqflite/sqflite.dart';

/// Builds the redacted diagnostics bundle that can be attached — only with
/// explicit user opt-in — to an in-app feedback report.
///
/// This is an explicit **allowlist**: app version/build, OS version, device
/// brand/model, aggregate database counts, recent logs and breadcrumbs.
/// It must NEVER contain device identifiers (IMEI, serial, androidId, GAID,
/// MAC, IP — `device_info_plus` v11 does not even expose them), credentials,
/// database contents (product names, stores, prices), photos, or free text
/// typed by the user.
class DiagnosticsService {
  /// Creates the service. Limits are injectable for tests.
  const DiagnosticsService({
    this.maxBundleBytes = defaultMaxBundleBytes,
    this.maxLogLines = defaultMaxLogLines,
    this.maxBreadcrumbs = defaultMaxBreadcrumbs,
  });

  /// Default hard cap for the whole bundle: 40 KB (keeps pre-filled issue
  /// URLs well under server limits).
  static const int defaultMaxBundleBytes = 40 * 1024;

  /// Default number of in-memory log entries included.
  static const int defaultMaxLogLines = 100;

  /// Default number of breadcrumbs included.
  static const int defaultMaxBreadcrumbs = 50;

  /// Maximum characters kept per bundle section line.
  static const int _maxLineLength = 500;

  /// Hard cap for the whole bundle in bytes.
  final int maxBundleBytes;

  /// Number of in-memory log entries included.
  final int maxLogLines;

  /// Number of breadcrumbs included.
  final int maxBreadcrumbs;

  /// Tables whose row counts are included as aggregate numbers.
  static const List<String> _countedTables = <String>[
    'inventories',
    'inventory',
    'shopping_list',
    'price_entries',
    'products',
  ];

  /// Assembles the diagnostics bundle from allowlisted sources.
  ///
  /// [packageInfo] and [androidInfo] come from platform plugins (injected so
  /// tests can pass fakes), [database] provides aggregate counts only, and
  /// [logFileTail] are the last lines of the rotating log file.
  Future<String> buildBundle({
    PackageInfo? packageInfo,
    AndroidDeviceInfo? androidInfo,
    Database? database,
    List<String>? logFileTail,
  }) async {
    final buffer = StringBuffer();

    _section(buffer, 'App', <String>[
      if (packageInfo != null) ...[
        'version: ${packageInfo.version} (${packageInfo.buildNumber})',
        'package: ${packageInfo.packageName}',
      ],
    ]);

    if (androidInfo != null) {
      final osLine =
          'Android ${androidInfo.version.release} '
          '(API ${androidInfo.version.sdkInt})';
      final deviceLine =
          '${androidInfo.manufacturer} ${androidInfo.model} '
          '(${androidInfo.brand})';
      _section(buffer, 'OS', <String>[
        osLine,
        'physical device: ${androidInfo.isPhysicalDevice}',
      ]);
      _section(buffer, 'Device', <String>[deviceLine]);
    }

    if (database != null) {
      await _databaseSection(buffer, database);
    }

    final entries = snapshotLogBuffer().reversed.take(maxLogLines).toList();
    if (entries.isNotEmpty) {
      _section(buffer, 'Recent logs (last $maxLogLines)', <String>[
        for (final entry in entries.reversed) entry.toString(),
      ]);
    }

    final crumbs = snapshotBreadcrumbs().reversed.take(maxBreadcrumbs).toList();
    if (crumbs.isNotEmpty) {
      _section(buffer, 'Breadcrumbs (last $maxBreadcrumbs)', crumbs.reversed);
    }

    if (logFileTail != null && logFileTail.isNotEmpty) {
      _section(buffer, 'Log file tail', logFileTail);
    }

    return truncate(buffer.toString(), maxBundleBytes);
  }

  void _section(StringBuffer buffer, String title, Iterable<String> lines) {
    buffer
      ..writeln('## $title')
      ..writeln();
    for (final line in lines) {
      buffer.writeln('- ${truncate(redact(line), _maxLineLength)}');
    }
    buffer.writeln();
  }

  Future<void> _databaseSection(StringBuffer buffer, Database db) async {
    final counts = <String>[];
    for (final table in _countedTables) {
      try {
        final rows = await db.rawQuery('SELECT COUNT(*) AS n FROM $table');
        final n = rows.isEmpty ? 0 : (rows.first['n'] as num? ?? 0).toInt();
        counts.add('$table: $n');
      } on Exception {
        // Table may not exist in older schemas; skip instead of failing.
      }
    }
    _section(buffer, 'Database', <String>[
      'schema version: ${await db.getVersion()}',
      ...counts,
    ]);
  }
}
