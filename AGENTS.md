# AGENTS.md — Pantry App

## First steps in a fresh clone

```bash
nix develop            # Flutter + Dart + JDK 21 + Android SDK (nixos-26.05)
bash tool/setup.sh     # git hooks + flutter pub get
```

## Quality gates (NEVER skip)

- **pre-commit hook**: `dart format --set-exit-if-changed`,
  `dart analyze --fatal-infos --fatal-warnings` and `dart run custom_lint`
  must pass.
- **pre-push hook**: format + analyze + custom_lint + `flutter test --concurrency=2 test/`.
- CI (`.github/workflows/ci.yml`) re-runs all gates through `nix develop`.
- `analysis_options.yaml` is intentionally maximal: `very_good_analysis` +
  strict language modes (strict-cast, strict-inference, strict-raw-types) +
  a long explicit strict rule list + `custom_lint` with `riverpod_lint`.
  Do not weaken it.
- `dart analyze` and `flutter analyze` run the same analyzer; here `dart` is
  the Dart SDK bundled with the Nix Flutter package, so results match
  `flutter analyze` without the Flutter CLI overhead. We use `dart analyze`.

## Rules

1. All user-visible strings go in `lib/l10n/app_en.arb` (and `app_pt.arb`).
   Run `flutter gen-l10n` after changing ARB files.
2. Tests for all new code (mocktail for mocks; sqflite_common_ffi for DB
   tests). Unit tests in `test/unit`, widget tests in `test/widget`, E2E in
   `integration_test` (run via `bash tool/e2e_emulator.sh`).
3. `Product.source` must be `api` or `manual`. Never omit it.
4. No emoji anywhere (code, docs, commits, ARB strings).
5. Snackbar feedback goes through `SnackbarHelper`; destructive actions get
   an undo action.
6. Never log secrets or PII.
7. Keep README.md and this file in sync with the codebase.

## Workflow

- Branch from `main`: `git checkout -b feat/description`
- Hooks run automatically; push; open a PR; CI must be green; squash-merge.
- Never commit directly to `main`.
