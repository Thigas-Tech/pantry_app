# lib/database/ — SQLite persistence (sqflite)

Database helper and DAOs. Schema migrations are versioned in `database_helper.dart` (`databaseVersion`); add a new `onUpgrade` step for every schema change — never edit old migration steps.

## What belongs here

- `database_helper.dart`, `inventories_dao.dart`, `inventory_dao.dart`, `product_dao.dart`, `scan_history_dao.dart`, `shopping_list_dao.dart`, `store_dao.dart`, `price_entry_dao.dart`, `feedback_queue_dao.dart` (v4: offline outbox for in-app feedback), `receipt_dao.dart` + `alias_dao.dart` (v5: NFC-e receipts, receipt items and per-store product aliases; `inventory.last_unit_price`/`purchase_store` added in v5).
- `upsertReceipt` must update-in-place, never `ConflictAlgorithm.replace` — a REPLACE fires `ON DELETE CASCADE` and wipes `receipt_items`.

## What does NOT belong here

- Business rules or UI (go to `lib/providers/` / `lib/screens/`).
- Cached product payloads are stored as protobuf BLOBs (see `protos/` when the gRPC backend lands) — the schema lives here, the serialization in `lib/services/`.
