/// Entry point of the app: installs global error capture (framework, async and
/// root-zone), wires the structured logger to the rotating log file,
/// initializes local notifications, prunes the stale product cache and runs
/// [PantryApp] inside a [ProviderScope].
/// Startup work that is not needed for the first frame is scheduled after it
/// (non-blocking cold start).
library;

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/app.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/diagnostics_provider.dart';
import 'package:pantry_app/providers/notification_provider.dart';
import 'package:pantry_app/utils/logger.dart';

/// Application entry point.
///
/// Installs global error capture (framework errors, unhandled async/platform
/// errors and a guarded root zone), routes every structured log entry to the
/// rotating log file, initializes local notifications, prunes the stale
/// product cache and runs the app inside a [ProviderScope].
Future<void> main() async {
  // Global error capture. Everything is redacted before being stored; the
  // default presenters are kept so debug console/logcat output is unchanged.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    logFatal(
      'Flutter framework error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    logFatal('Unhandled async error', error: error, stackTrace: stack);
    return true; // Mark as handled: it was captured in-app.
  };
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      final container = ProviderContainer();
      // Persist every structured log entry to the rotating log file.
      setLogEntrySink(container.read(logFileWriterProvider).write);
      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const PantryApp(),
        ),
      );
      // Cold-start: run the blocking startup work (notifications, stale
      // cache prune) AFTER the first frame instead of before runApp.
      unawaited(_postFrameStartup(container));
    },
    (error, stack) {
      logFatal('Error in root zone', error: error, stackTrace: stack);
    },
  );
}

int _twoMonthsMillis() =>
    DateTime.now().millisecondsSinceEpoch -
    const Duration(days: 60).inMilliseconds;

/// Startup work that must not delay the first frame: notification setup and
/// stale product-cache pruning. Runs after [runApp]; failures are logged,
/// never fatal.
Future<void> _postFrameStartup(ProviderContainer container) async {
  try {
    await container.read(notificationServiceProvider).initialize();
    final db = await container.read(databaseProvider.future);
    final removed = await const ProductDao().pruneStaleCache(
      db,
      _twoMonthsMillis(),
    );
    if (removed > 0) {
      logInfo(
        'Startup: pruned $removed stale cached products',
        tag: 'lifecycle',
      );
    }
  } on Exception catch (error, stackTrace) {
    logError(
      'Startup initialization failed',
      tag: 'lifecycle',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
