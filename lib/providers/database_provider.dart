/// Riverpod providers for the shared [DatabaseHelper] singleton and the open
/// [Database]; invalidate to reload data.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:sqflite/sqflite.dart';

/// Provides the shared [DatabaseHelper] singleton.
final databaseHelperProvider = Provider<DatabaseHelper>(
  (ref) => DatabaseHelper(),
);

/// Provides the open [Database]. Reads invalidate this to reload data.
final databaseProvider = FutureProvider<Database>((ref) async {
  final helper = ref.watch(databaseHelperProvider);
  return helper.database;
});
