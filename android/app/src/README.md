# android/app/src/ — Android source sets

Standard Flutter Android source sets. Only `main/` carries project code; `debug/` and `profile/` exist solely to override the application id for those build types.

## What belongs here (main/)

- `main/` — `MainActivity.kt`, `ConsentChannel.kt` (MethodChannel `pantry_app/consent` wrapping the native UMP SDK), `AndroidManifest.xml` (AD_ID permission, AdMob `APPLICATION_ID` placeholder), resources (`res/values-pt/` for pt strings, launcher icons).

## What does NOT belong here

- Keystores or `key.properties` (CI injects them from GitHub secrets; gitignored), downloaded SDK/NDK folders (Nix store / `~/.cache/pantry-app/android-sdk`).
