#!/usr/bin/env bash
# Full quality gate: format check, analyze (fatal infos+warnings), custom_lint.
# Run inside `nix develop`.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# Generated files are excluded from formatting (regenerate with gen-l10n / gen_protos.sh).
DART_FILES=$(find lib test integration_test tool -name '*.dart' ! -name 'app_localizations*.dart' ! -path 'lib/generated/*')

echo "==> dart format (check)"
# ignore: avoid-unused-dart-files
# shellcheck disable=SC2086
dart format --output=none --set-exit-if-changed $DART_FILES

echo "==> dart analyze (fatal infos + warnings)"
dart analyze --fatal-infos --fatal-warnings lib/ test/ integration_test/

echo "==> custom_lint (riverpod_lint)"
dart run custom_lint

echo "==> Quality gate passed."
