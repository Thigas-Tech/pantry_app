# integration_test/ — end-to-end tests on a real emulator

`app_test.dart` runs with `flutter drive`/`flutter test` on an Android emulator provided by the Nix `e2e` dev shell (`.#e2e`). Executed by the weekly `e2e.yml` workflow, not on every PR.

## What belongs here

- Full user flows: boot, scan, add to inventory, shopping list.

## What does NOT belong here

- Fast unit/widget tests (go to `test/`) — keep this suite small so the weekly job stays green and quick.
