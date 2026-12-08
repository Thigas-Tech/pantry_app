# lib/models/ — plain data classes

Immutable-ish data models mapped 1:1 to database tables or API responses: `Pantry`, `InventoryEntry`, `InventoryItem`, `Product`, `ScanHistoryEntry`, `ShoppingItem`.

## What belongs here

- `fromMap`/`toMap` (SQLite) and `fromJson`/`toJson` (OFF API) conversions.
- `Store` and `PriceEntry` back the per-store price history (schema v3).
- `ChangelogEntry` is parsed from `assets/changelog/whats_new_*.json`.
- `FeedbackReport` + `FeedbackType` back the in-app feedback offline queue (schema v4).
- `Receipt`, `ReceiptItem`, `ProductAlias` back the NFC-e receipt reader (schema v5); `ProductAlias.normalizeDescription` strips accents/punctuation so "ask once" matches across receipts.
- `ProEntitlement` is the locally cached Pro purchase record (product id + date + hash of verification data; the raw token is never persisted).

## What does NOT belong here

- Queries (go to `lib/database/`), network (go to `lib/services/`), UI (go to `lib/widgets/`).
