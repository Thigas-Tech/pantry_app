# Changelog

## [1.0.0+1] — Restart

### Added

- Clean restart of the app from the MVP core: pantry inventory with barcode
  scanning (ML Kit), Open Food Facts v3 lookup with offline-first SQLite
  cache, expiry tracking with local notifications, shopping list, manual
  product entry, Nutri-Score badges, multiple pantries, en/pt localization,
  Material You theming.
- Nix flake (nixos-26.05) providing Flutter, JDK 21 and the Android SDK with
  emulator, system images and NDK; CI/CD on GitHub Actions driven by Nix;
  headless-emulator E2E job (weekly + on demand).
- Maximum-strictness quality gates: very_good_analysis + strict lint rules,
  80-char `dart format`, pre-commit/pre-push git hooks.
