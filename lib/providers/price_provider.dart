/// Riverpod providers for price history: entries per barcode, per-store series
/// for the charts, cheapest-store and monthly-spending aggregations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/price_entry_dao.dart';
import 'package:pantry_app/database/store_dao.dart';
import 'package:pantry_app/models/price_entry.dart';
import 'package:pantry_app/models/store.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/services/price_service.dart';

/// Provides the shared [PriceService].
final priceServiceProvider = Provider<PriceService>(
  (ref) => PriceService(databaseHelper: ref.watch(databaseHelperProvider)),
);

/// Full price history for a barcode, newest first.
final priceHistoryProvider = FutureProvider.family<List<PriceEntry>, String>(
  (ref, barcode) => ref.watch(priceServiceProvider).history(barcode),
);

/// Most recent price per store for a barcode, cheapest first.
final latestPricesProvider = FutureProvider.family<List<PriceEntry>, String>(
  (ref, barcode) => ref.watch(priceServiceProvider).latestPerStore(barcode),
);

/// Cheapest known price-per-unit for a barcode.
final cheapestStoreProvider = FutureProvider.family<PriceEntry?, String>(
  (ref, barcode) => ref.watch(priceServiceProvider).cheapestStore(barcode),
);

/// Monthly spending totals (BRL), chronological.
final monthlySpendingProvider = FutureProvider<List<Map<String, Object?>>>(
  (ref) => ref.watch(priceServiceProvider).monthlySpending(),
);

/// Total spent per store name.
final spendingPerStoreProvider = FutureProvider<List<Map<String, Object?>>>(
  (ref) => ref.watch(priceServiceProvider).spendingPerStore(),
);

/// All known stores.
final storesProvider = FutureProvider<List<Store>>(
  (ref) => ref.watch(priceServiceProvider).stores(),
);

/// Records a price entry and invalidates every price-related provider for
/// the entry's barcode plus the aggregate metrics providers.
final recordPriceProvider =
    Provider<Future<PriceEntry> Function(PriceEntry entry)>(
      (ref) => (entry) async {
        final db = await ref.read(databaseHelperProvider).database;
        final store = await const StoreDao().upsertByName(db, entry.storeName);
        final stored = await const PriceEntryDao().insert(
          db,
          PriceEntry(
            barcode: entry.barcode,
            storeId: store.id,
            storeName: store.name,
            price: entry.price,
            purchasedAt: entry.purchasedAt,
            quantity: entry.quantity,
            unit: entry.unit,
            discount: entry.discount,
            inventoryId: entry.inventoryId,
          ),
        );
        ref
          ..invalidate(priceHistoryProvider(entry.barcode))
          ..invalidate(latestPricesProvider(entry.barcode))
          ..invalidate(cheapestStoreProvider(entry.barcode))
          ..invalidate(monthlySpendingProvider)
          ..invalidate(spendingPerStoreProvider)
          ..invalidate(storesProvider);
        return stored;
      },
    );
