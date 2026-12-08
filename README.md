# Pantry App

An offline-first Flutter application to manage your pantry inventory and
track expiration dates. Scan barcodes, look up products via Open Food Facts,
and never waste food again.

Android-only. MIT license.

## Features (MVP)

- **Barcode scanning** — camera-based via Google ML Kit (`mobile_scanner`)
- **Product lookup** — name, brand, nutrition, Nutri-Score and image from the
  Open Food Facts v3 API (no auth needed for reads)
- **Offline-first** — products are cached in local SQLite; known items work
  without internet; the API is skipped (with a warning) when offline
- **Multiple pantries** — create, rename, delete and switch named pantries
- **Expiry tracking** — items grouped into Expired / Expiring soon / Good
- **Local notifications** — reminders one day before expiry and on expiry day
- **Shopping list** — free-text items per pantry, mark purchased, clear or
  move purchased items into the pantry
- **Manual product entry** — for unknown barcodes or offline use
- **Nutri-Score badges** — A–E on cards and product detail
- **Localization** — English and Portuguese (system locale by default)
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
  `nix develop` on every PR: static testing, unit tests, widget tests and a
  debug APK build.

## Project structure

```
lib/
  main.dart               # entry point
  app.dart                # MaterialApp (theme, locale, shell)
  database/               # DatabaseHelper (frozen v1 baseline) + DAOs
  models/                 # Product, Pantry, InventoryItem, ShoppingItem, ...
  services/               # ProductRepository (cache+OFF), OffApiClient,
                          # NotificationService
  providers/              # Riverpod providers
  screens/                # PantryShell, Home, Scanner, ProductDetail, ...
  widgets/                # InventoryCard, NutriScoreBadge, EmptyPantry
  l10n/                   # app_en.arb / app_pt.arb (flutter gen-l10n)
  utils/                  # logger, snackbar helper, date helpers
test/unit, test/widget    # unit + widget tests
integration_test/         # E2E on emulator (tool/e2e_emulator.sh)
tool/                     # setup.sh, e2e_emulator.sh
.githooks/                # pre-commit, pre-push
flake.nix                 # NixOS 26.05 dev shell (Flutter + Android SDK)
```

## Tech stack

| Category         | Technology                              |
|------------------|-----------------------------------------|
| Framework        | Flutter (stable, via nixos-26.05)      |
| Language         | Dart 3.12+                              |
| State management | Riverpod 3.x                            |
| Local database   | SQLite (sqflite)                        |
| HTTP             | http (Open Food Facts v3)               |
| Barcode scanning | mobile_scanner (ML Kit)                 |
| Notifications    | flutter_local_notifications + timezone  |
| Connectivity     | internet_connection_checker             |
| Theming          | dynamic_color (Material You)            |
| Testing          | flutter_test, integration_test, mocktail|
| Lint/format      | very_good_analysis + strict rules       |
| DevOps           | Nix flake + GitHub Actions              |

## License

MIT
