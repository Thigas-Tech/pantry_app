/// Riverpod providers for the NFC-e receipt flow: consulta client, import
/// service, pending-fetch outbox and alias-resolution state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/database/alias_dao.dart';
import 'package:pantry_app/database/receipt_dao.dart';
import 'package:pantry_app/models/receipt.dart';
import 'package:pantry_app/models/receipt_item.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/services/nfce_client.dart';
import 'package:pantry_app/services/receipt_import_service.dart';

/// Provides the NFC-e consulta HTTP client (mockable in tests).
final nfceClientProvider = Provider<NfceClient>((ref) => NfceClient());

/// Provides the receipt import service.
final receiptImportServiceProvider = Provider<ReceiptImportService>(
  (ref) => ReceiptImportService(client: ref.watch(nfceClientProvider)),
);

/// Provides the receipt DAO.
final receiptDaoProvider = Provider<ReceiptDao>((ref) => const ReceiptDao());

/// Provides the alias DAO.
final aliasDaoProvider = Provider<AliasDao>((ref) => const AliasDao());

/// Loads one receipt by access key (null when unknown).
final receiptProvider = FutureProvider.family<Receipt?, String>((
  ref,
  chave,
) async {
  final db = await ref.watch(databaseProvider.future);
  return ref.watch(receiptDaoProvider).getReceipt(db, chave);
});

/// Lists the items of a receipt.
final receiptItemsProvider = FutureProvider.family<List<ReceiptItem>, String>((
  ref,
  chave,
) async {
  final db = await ref.watch(databaseProvider.future);
  return ref.watch(receiptDaoProvider).items(db, chave);
});

/// Receipts waiting for a fetch (offline queue).
final pendingReceiptsProvider = FutureProvider<List<Receipt>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return ref.watch(receiptDaoProvider).receiptsByStatus(db, 'pending_fetch');
});

/// Retries all pending receipt fetches. Returns how many were fetched.
final flushPendingReceiptsProvider = Provider<Future<int> Function()>(
  (ref) => () async {
    final db = await ref.read(databaseProvider.future);
    final fetched = await ref
        .read(receiptImportServiceProvider)
        .flushPending(db);
    ref.invalidate(pendingReceiptsProvider);
    return fetched;
  },
);
