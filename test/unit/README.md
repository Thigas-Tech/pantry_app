# test/unit/ — unit tests

Pure unit tests for services, DAOs, providers and utils, run by `flutter test` in CI. Databases use `sqflite_common_ffi` (in-memory), HTTP uses mocktail mocks of `http.Client`, platform plugins use fake platform interfaces (`path_provider_platform_interface`, `plugin_platform_interface`).

## What belongs here

- One `*_test.dart` per unit under test, mirroring the `lib/` structure.
- Migration tests follow the pattern of `database_migration_test.dart` (build a db at each old version, upgrade, assert).

## What does NOT belong here

- Widget tests (`test/widget/`), end-to-end tests (`integration_test/`), reusable fakes (`test/fakes/`), data files (`test/fixtures/`).
