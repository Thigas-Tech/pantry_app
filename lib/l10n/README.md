# lib/l10n/ — localization (gen-l10n)

Source of truth is the ARB files: `app_en.arb` (base) and `app_pt.arb` (Portuguese; covers pt-BR via the `localeResolutionCallback` in `lib/app.dart`).

## What belongs here

- `app_en.arb`, `app_pt.arb` — add new keys to BOTH files with matching placeholders.
- Generated files `app_localizations*.dart` — checked in on purpose; CI regenerates them (`flutter gen-l10n`, config in `l10n.yaml`) and fails if they drift or if `untranslated.json` is non-empty.

## What does NOT belong here

- Hand edits to `app_localizations*.dart` — they are overwritten by `flutter gen-l10n`.
- Other locales for now — only `en` and `pt` are supported in this phase.
