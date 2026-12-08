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
- `nfce_qr_parser.dart` — parses NFC-e QR Code URLs (v1 `chNFe=`, v2/v3 `p=chave|...`, NT 2025.001) and validates the 44-digit access key (model 65 + UF + mod-11). The full QR URL is never logged or stored (it may embed the consumer CPF).
- `nfce_uf_registry.dart` — maps IBGE UF codes to UF and builds the per-state SEFAZ consulta URL (SVRS + state overrides, ENCAT table).
- `nfce_client.dart` — fetches the NFC-e by the full QR URL (chave-only consulta often requires CAPTCHA); gzip, timeouts, captcha detection; injectable `http.Client`.
- `nfce_parser.dart` — parses the NFC-e XML (`package:xml`, never reads `dest/CPF`) and, best-effort, the DANFE HTML consulta page.
- `receipt_import_service.dart` — idempotent fetch/store of receipts, ask-once alias resolution (cEAN cache → per-store alias), import into a pantry with last price/store, offline `pending_fetch` outbox and undo.
- `purchase_gateway.dart` — fakeable abstraction over Google Play Billing (`in_app_purchase` 3.3.1, android 0.5.0 pinned for PBL 8); real impl `InAppPurchaseGateway`.
- `consent_service.dart` — fakeable UMP consent abstraction; real impl talks to the native UMP SDK (bundled with the ads SDK) through the `pantry_app/consent` MethodChannel (`ConsentChannel.kt`) — the `user_messaging_platform` Flutter plugin is intentionally NOT used (no AGP 8 namespace in its last release).
- `ad_service.dart` — fakeable AdMob gateway (`google_mobile_ads` 9.2.0) + banner ad unit id resolution (`--dart-define`, Google test id fallback).
- `backup_service.dart` — Pro local backup: zip with the SQLite file (WAL checkpointed) + all cached WebP images; import replaces both (previous db kept as `.preimport`).

## What does NOT belong here

- State exposed to UI (go to `lib/providers/`).
- SQL schema/DAOs (go to `lib/database/`).
