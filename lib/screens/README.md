# lib/screens/ — full-page widgets (routes)

One file per screen, named `*_screen.dart`. Screens are registered as routes and receive arguments via constructors; they read/write state through providers in `lib/providers/`, never directly through DAOs.

## What belongs here

- `home_screen.dart`, `pantry_shell.dart`, `scanner_screen.dart`, `product_detail_screen.dart`, `add_product_screen.dart`, `add_to_inventory_screen.dart`, `manage_inventories_screen.dart`, `shopping_list_screen.dart`, `settings_screen.dart`, `metrics_screen.dart`, `price_history_screen.dart`, `feedback_screen.dart`, `receipt_review_screen.dart` (NFC-e items, identify-once, import with undo), `pro_screen.dart` (Pantry Pro paywall: products with localized prices, purchase buttons, restore).
- Page-level composition and navigation only.

## What does NOT belong here

- Reusable UI pieces (go to `lib/widgets/`).
- Business logic and persistence (go to `lib/providers/` / `lib/database/`).
- Network calls (go to `lib/services/`).
