# lib/ — application source code

All Dart source of the app lives here. Entry point: `main.dart`.

## What belongs here

- `app.dart` — root `MaterialApp` wiring (theme, localization, providers).
- Feature folders by layer: `screens/`, `widgets/`, `providers/`, `services/`, `database/`, `models/`, `utils/`, `l10n/`.
- `l10n/` also contains the generated `app_localizations*.dart` files — they are checked in because CI regenerates and diffs them; do not hand-edit.

## What does NOT belong here

- Tests (go to `test/` or `integration_test/`).
- Build scripts (go to `tool/`).
- Generated API docs (go to `doc/api/`, published to GitHub Pages).
- Secrets or keys — never commit credentials; CI uses GitHub secrets.
