# tool/ — developer scripts

Shell scripts used locally and in CI. All of them run inside the Nix dev shell (`nix develop`).

## What belongs here

- `quality_gate.sh` — format + `dart analyze --fatal-infos --fatal-warnings` + `custom_lint` + tests (also enforced by git hooks).
- `setup.sh` — first-time environment setup.
- `e2e_emulator.sh` — boots the emulator and runs `integration_test/`.
- `pub_deps.sh`, `pub_inspect.sh`, `pub_versions.sh` — dependency inspection helpers.

## What does NOT belong here

- Anything that requires secrets in the repo — use environment variables / GitHub secrets.
