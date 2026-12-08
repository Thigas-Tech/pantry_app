# lib/widgets/ — reusable UI components

Small, presentational widgets shared by two or more screens. Named `*.dart` after the widget (e.g. `inventory_card.dart` → `InventoryCard`).

## What belongs here

- Cards, badges, empty states (`inventory_card.dart`, `nutriscore_badge.dart`, `empty_pantry.dart`).
- `cached_product_image.dart` — product image with local WebP disk cache.
- `add_price_sheet.dart` — bottom sheet to record a price at a store.

## What does NOT belong here

- Full pages/routes (go to `lib/screens/`).
- Data access or HTTP (go to `lib/services/` / `lib/providers/`).
