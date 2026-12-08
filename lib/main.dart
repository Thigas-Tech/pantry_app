import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/app.dart';
import 'package:pantry_app/database/product_dao.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/notification_provider.dart';
import 'package:pantry_app/utils/logger.dart';

/// Application entry point.
///
/// Initializes local notifications, prunes the stale product cache and runs
/// the app inside a [ProviderScope].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  try {
    await container.read(notificationServiceProvider).initialize();
    final db = await container.read(databaseProvider.future);
    final removed = await const ProductDao().pruneStaleCache(
      db,
      _twoMonthsMillis(),
    );
    if (removed > 0) {
      logInfo('Startup: pruned $removed stale cached products');
    }
  } on Exception catch (error, stackTrace) {
    logError('Startup initialization failed', error, stackTrace);
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const PantryApp()),
  );
}

int _twoMonthsMillis() =>
    DateTime.now().millisecondsSinceEpoch -
    const Duration(days: 60).inMilliseconds;
