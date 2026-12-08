# .github/workflows/ — CI/CD pipelines

All jobs build/test inside the Nix flake (`nix develop .#ci` / `.#e2e`) so local and CI environments are identical.

## What belongs here

- `ci.yml` — on PRs and pushes: format check, static analysis (`dart analyze --fatal-infos --fatal-warnings` + `custom_lint`), unit/widget tests, debug APK build. Heavy jobs are skipped on pushes to `main` (they already ran on the PR).
- `e2e.yml` — weekly emulator end-to-end run via `.#e2e`.
- `deploy-playstore.yml` — runs only when a GitHub release is published (tag `vX.Y.Z`/`vX.Y.Z+N`); derives the app version from the tag and uploads the signed AAB to the Play Store internal track using repository secrets.
- `docs.yml` — on pushes to `main`: generates `dart doc` API docs and publishes them to the `gh-pages` branch (GitHub Pages).

## What does NOT belong here

- Secrets in YAML — use `secrets.*` references only.
- Steps that download tools outside Nix (keep the toolchain 100% from `flake.nix`).
