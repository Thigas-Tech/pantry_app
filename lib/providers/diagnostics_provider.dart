/// Riverpod providers for diagnostics: the rotating on-disk log writer, the in-
/// memory log buffer and the breadcrumbs used by the feedback diagnostics
/// bundle.
library;

import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/services/diagnostics_service.dart';
import 'package:pantry_app/services/log_file_writer.dart';

/// Provides the rotating on-disk log writer (512 KB x 3 files).
///
/// Disposed with the container; [LogFileWriter.flush] is also called on app
/// lifecycle pause/hide/detach (see `lib/app.dart`).
final logFileWriterProvider = Provider<LogFileWriter>((ref) {
  final writer = LogFileWriter();
  ref.onDispose(writer.dispose);
  return writer;
});

/// Provides the app package info (version, build number, package name).
final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) async => PackageInfo.fromPlatform(),
);

/// Provides Android device info, or null on non-Android platforms.
final androidInfoProvider = FutureProvider<AndroidDeviceInfo?>((ref) async {
  if (!Platform.isAndroid) return null;
  return DeviceInfoPlugin().androidInfo;
});

/// Provides the diagnostics bundle builder.
final diagnosticsServiceProvider = Provider<DiagnosticsService>(
  (ref) => const DiagnosticsService(),
);

/// Builds the full redacted diagnostics bundle, wiring the real platform
/// plugins, database counts and log file tail. Only used when the user
/// explicitly opts in to attaching diagnostics to a feedback report.
final diagnosticsBundleProvider = FutureProvider<String>((ref) async {
  final service = ref.watch(diagnosticsServiceProvider);
  final packageInfo = await ref.watch(packageInfoProvider.future);
  final androidInfo = await ref.watch(androidInfoProvider.future);
  final db = await ref.watch(databaseProvider.future);
  final logFileTail = await ref
      .watch(logFileWriterProvider)
      .readTail(DiagnosticsService.defaultMaxLogLines);
  return service.buildBundle(
    packageInfo: packageInfo,
    androidInfo: androidInfo,
    database: db,
    logFileTail: logFileTail,
  );
});
