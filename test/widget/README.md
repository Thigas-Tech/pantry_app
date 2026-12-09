# test/widget/ — widget tests

Widget tests run by `flutter test` in CI. Screens are tested inside a `ProviderScope` with overridden providers (in-memory database, fake gateways from `test/fakes/`).

## What belongs here

- One `*_test.dart` per screen/widget, pumping the widget with the real `AppLocalizations` delegates.

## What does NOT belong here

- Unit tests (`test/unit/`), emulator end-to-end tests (`integration_test/`).
