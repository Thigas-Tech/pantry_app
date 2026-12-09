/// Riverpod providers for the Open Food Facts layer: the HTTP client and the
/// offline-first product repository.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/services/off_api_client.dart';
import 'package:pantry_app/services/product_repository.dart';

/// Provides the shared [OffApiClient].
final offApiClientProvider = Provider<OffApiClient>((ref) => OffApiClient());

/// Provides the shared [ProductRepository].
final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    offApiClient: ref.watch(offApiClientProvider),
  ),
);
