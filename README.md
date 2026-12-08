# Pantry App

An offline-first Flutter application to manage your pantry inventory and
track expiration dates. Scan barcodes, look up products via Open Food Facts,
and never waste food again.

Android-only. MIT license.

## Features

- **Barcode scanning** — camera-based via Google ML Kit (`mobile_scanner`)
- **Product lookup** — name, brand, nutrition, Nutri-Score and image from the
  Open Food Facts v3 API, with conditional requests (ETag / If-None-Match /
  304), gzip and 429/Retry-After handling
- **Offline-first cache** — products cached in local SQLite, serialized as
  **protobuf** (`protos/product_cache.proto` → `lib/generated/`, ready for a
  future gRPC backend); known items work without internet
- **WebP image cache** — product photos stored locally as WebP for smaller
  disk usage
- **Multiple pantries** — create, rename, delete and switch named pantries
- **Expiry tracking** — items grouped into Expired / Expiring soon / Good
- **Local notifications** — reminders one day before expiry and on expiry day
- **Shopping list** — free-text items per pantry, mark purchased, clear or
  move purchased items into the pantry
- **Price history & data** — record prices per store, see price-over-time
  charts per store, cheapest-store suggestions and a **Data** tab with
  monthly spending and per-store charts (fl_chart)
- **Product contribution** — submit new products and photos to Open Food
  Facts via `openfoodfacts-dart` (credentials via `--dart-define`, never in
  the repo)
- **Manual product entry** — for unknown barcodes or offline use
- **Nutri-Score badges** — A–E on cards and product detail
- **Localization** — English and Portuguese, with a CI gate that fails on
  untranslated strings (`flutter gen-l10n` + `untranslated.json`)
- **Structured logging & diagnostics** — redacted logs (never PII/secrets),
  in-memory ring buffer + breadcrumbs, rotating log file on disk (512 KB x 3),
  global crash capture (`FlutterError.onError` + `PlatformDispatcher.onError`),
  and an allowlist-only diagnostics bundle for opt-in feedback reports
- **In-app feedback** — bug reports / feature requests delivered as
  pre-filled public GitHub issues (no tokens, `mailto:` fallback), offline
  queue with backoff, LGPD opt-in diagnostics, privacy policy in-repo
- **NFC-e receipt reader** — scan the fiscal receipt QR Code in the scanner;
  the app fetches the note from the state SEFAZ portal (per-UF, no
  certificate), resolves items by barcode or a per-store "ask once" alias,
  and imports them into the pantry with last paid price + store recorded
  (schema v5: `receipts`, `receipt_items`, `product_aliases`; LGPD: the QR
  URL and consumer CPF are never logged or stored)
- **Material You** — dynamic colors from the wallpaper, light/dark/system theme

## Dev environment (Nix)

Everything (Flutter, Dart, JDK 21, Android SDK with emulator, system images
and NDK) is provided by the flake, pinned to **NixOS 26.05**:

```bash
nix develop          # enter the dev shell
bash tool/setup.sh   # activate git hooks + pub get (once per clone)
```

Useful commands inside the shell:

```bash
flutter run                          # run on a connected device/emulator
flutter test --concurrency=2 test/   # unit + widget tests
flutter build apk --debug            # debug APK
bash tool/e2e_emulator.sh            # integration tests on a headless emulator
```

### Emulator (all via Nix)

The flake's Android SDK ships the emulator and `google_apis` x86_64 system
images. `tool/e2e_emulator.sh` creates an AVD in a writable home, boots the
emulator headless (`-no-window -gpu swiftshader_indirect`, works without KVM)
and runs `flutter test integration_test -d emulator-5554`. See
`.github/workflows/e2e.yml` for the CI version (weekly + on demand).

## Quality gates

- **Git hooks** (`.githooks/`, activated by `tool/setup.sh`):
  - `pre-commit`: `dart format --set-exit-if-changed` + `dart analyze --fatal-infos --fatal-warnings`
  - `pre-push`: format + analyze + full `flutter test`
- **Linter**: `analysis_options.yaml` includes `very_good_analysis` plus an
  explicit maximal strict rule set (strict-cast, strict-inference,
  strict-raw-types, `require_trailing_commas`, `always_declare_return_types`,
  …). The Dart LSP (`dart analysis-server`, bundled with the SDK) reads the
  same file, so editor squiggles match CI.
- **Formatter**: `dart format` with 80-char page width.
- **CI** (`.github/workflows/ci.yml`) runs the same gates through
  `nix develop` on every PR: static testing (including l10n coverage and
  protobuf drift checks), unit tests, widget tests and a debug APK build.
- **CD**: `deploy-playstore.yml` runs **only when a GitHub release is
  published** — the app version/versionCode is derived from the release tag
  and the signed AAB is uploaded to the Play Store internal track.
  `docs.yml` publishes the `dart doc` API documentation to GitHub Pages on
  every push to `main`. `e2e.yml` runs the emulator suite weekly.

## Project structure

```
lib/
  main.dart               # entry point
  app.dart                # MaterialApp (theme, locale, shell)
  database/               # DatabaseHelper (versioned migrations) + DAOs
  models/                 # Product, Store, PriceEntry, Pantry, ...
  services/               # ProductRepository (protobuf cache + OFF), OffApiClient
                          # (ETag/429/gzip), PriceService, OffSubmitService,
                          # NotificationService, ProductImageCache (WebP)
  providers/              # Riverpod providers
  screens/                # PantryShell, Home, Scanner, ProductDetail, Metrics, ...
  widgets/                # InventoryCard, NutriScoreBadge, AddPriceSheet, ...
  generated/              # protobuf Dart classes (tool/gen_protos.sh) — do not edit
  l10n/                   # app_en.arb / app_pt.arb (flutter gen-l10n)
  utils/                  # logger, snackbar helper, date helpers
protos/                   # protobuf schema sources (product_cache.proto)
test/unit, test/widget    # unit + widget tests
integration_test/         # E2E on emulator (tool/e2e_emulator.sh)
tool/                     # setup.sh, e2e_emulator.sh, gen_protos.sh, quality_gate.sh
.githooks/                # pre-commit, pre-push
flake.nix                 # NixOS 26.05 dev shell (Flutter + Android SDK + protoc)
```

Every directory has its own `README.md` explaining what belongs there.

## Tech stack

| Category         | Technology                              |
|------------------|-----------------------------------------|
| Framework        | Flutter (stable, via nixos-26.05)      |
| Language         | Dart 3.11 (Flutter 3.41.9)               |
| State management | Riverpod 3.x                            |
| Local database   | SQLite (sqflite), protobuf payloads     |
| HTTP             | http (Open Food Facts v3, ETag/gzip)    |
| Cache format     | protobuf (protoc via Nix)               |
| Charts           | fl_chart                                |
| Barcode scanning | mobile_scanner (ML Kit)                 |
| Product upload   | openfoodfacts-dart                      |
| Notifications    | flutter_local_notifications + timezone  |
| Connectivity     | internet_connection_checker             |
| Theming          | dynamic_color (Material You)            |
| Testing          | flutter_test, integration_test, mocktail|
| Lint/format      | very_good_analysis + strict rules       |
| DevOps           | Nix flake + GitHub Actions              |

## License

MIT
