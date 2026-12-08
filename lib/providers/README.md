# lib/providers/ — Riverpod state management

Riverpod providers/notifiers that expose app state to screens and coordinate services/DAOs. One concern per file.

## What belongs here

- `pantry_provider.dart`, `inventory_provider.dart`, `shopping_list_provider.dart`, `scan_history_provider.dart`, `off_provider.dart`, `connectivity_provider.dart`, `database_provider.dart`, `notification_provider.dart`, `settings_provider.dart`, `price_provider.dart`, `changelog_provider.dart`, `diagnostics_provider.dart` (log file writer, package/device info, diagnostics bundle), `feedback_provider.dart` (feedback service, pending count, queue flush), `receipt_provider.dart` (NFC-e client/import service, receipt + items, pending outbox flush), `entitlement_provider.dart` (purchase gateway, Pro entitlement cache in SharedPreferences, restore, `canCreatePantryProvider` free-tier gate: free = 2 pantries, Pro unlimited, existing pantries never removed), `pro_products_provider.dart` (store product list for the paywall), `backup_provider.dart` (export/import backup zip, Pro-gated, share/pick via share_plus/file_picker).

## What does NOT belong here

- UI (go to `lib/screens/` / `lib/widgets/`).
- Raw SQL or HTTP (go to `lib/database/` / `lib/services/`).
