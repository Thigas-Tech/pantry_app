# .github/ — GitHub configuration

Repository-level GitHub configuration: CI/CD workflows and issue templates.

## What belongs here

- `workflows/` — GitHub Actions workflows. All of them run inside the Nix flake (`nix develop .#ci` / `.#e2e`): `ci.yml` (format + analyze + custom_lint + tests on every PR), `e2e.yml` (emulator tests, weekly), `deploy-playstore.yml` (release AAB to the internal track, only on new release tags / manual dispatch on main), `docs.yml` (dart doc -> gh-pages on main).
- `ISSUE_TEMPLATE/` — issue forms; the in-app feedback feature deep-links into `issues/new` with these templates.

## What does NOT belong here

- Secrets: they live in GitHub repository secrets (see `gh secret list`), never in files. Keystores and `key.properties` are decoded in CI from `ANDROID_KEYSTORE_BASE64` / `KEY_PROPERTIES_BASE64` and are gitignored.
