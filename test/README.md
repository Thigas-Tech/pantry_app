# test/ — automated tests (flutter test)

Unit and widget tests run by `flutter test` in CI. Every new feature needs at least a unit test; screens need widget tests.

## What belongs here

- `unit/` — pure Dart/service tests with mocked dependencies (mocktail).
- `widget/` — widget tests with `ProviderScope` overrides.

## What does NOT belong here

- Device/emulator end-to-end tests (go to `integration_test/`).
- Test data files that are not Dart — keep fixtures inline or under `test/fixtures/`.
