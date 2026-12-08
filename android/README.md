# android/ — native Android project

Standard Flutter Android embedding. The build toolchain (SDK, NDK, build-tools, Gradle, JDK) comes from the Nix flake — do not install Android Studio components manually; the `ci`/`e2e` SDK compositions in `flake.nix` declare exactly what is needed (including NDK 28.2.13676358 required by the `:jni` plugin of `package:image`).

## What belongs here

- `app/build.gradle.kts` — app module config (`ndkVersion` pinned to the Nix-provided NDK).
- `app/src/main/` — Kotlin `MainActivity`, `AndroidManifest.xml`, resources (`res/values-pt/` for pt strings, launcher icons).
- `build.gradle.kts`, `settings.gradle.kts`, `gradle.properties` — project-level Gradle config.

## What does NOT belong here

- Keystores or `key.properties` — signing credentials are injected in CI from GitHub secrets (`ANDROID_KEYSTORE_BASE64`, `KEY_PROPERTIES_BASE64`); the files are gitignored.
- Downloaded SDK/NDK folders — those live in the Nix store / `~/.cache/pantry-app/android-sdk` overlay.
