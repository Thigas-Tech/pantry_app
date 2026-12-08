# lib/services/ — infrastructure and external integrations

Services that talk to the outside world or to the OS: HTTP, local database access helpers, notifications, image caching, repository layer.

## What belongs here

- `off_api_client.dart` — Open Food Facts HTTP client (injectable `http.Client` for tests).
- `product_repository.dart` — coordinates OFF API + local cache.
- `product_image_cache.dart` — product images cached locally as WebP.
- `notification_service.dart` — local notifications for expiring items.
- `price_service.dart` — per-store price history recording and aggregations.
- `changelog_service.dart` — loads localized what's-new entries and tracks the last seen version.
- `log_file_writer.dart` — rotating on-disk log file (JSON lines, 512 KB x 3).
- `diagnostics_service.dart` — builds the redacted, allowlist-only diagnostics bundle for feedback reports.
- `feedback_service.dart` — delivers feedback as pre-filled GitHub issue URLs (mailto fallback, offline queue with backoff).

## What does NOT belong here

- State exposed to UI (go to `lib/providers/`).
- SQL schema/DAOs (go to `lib/database/`).
