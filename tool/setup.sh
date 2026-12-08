#!/usr/bin/env bash
# One-time project setup: activates the committed git hooks and verifies the
# toolchain. Run inside `nix develop` (see flake.nix).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

git config core.hooksPath .githooks
echo "Git hooks ativados (.githooks -> pre-commit, pre-push)."

echo "Verificando toolchain:"
flutter --version | head -1
dart --version
java -version 2>&1 | head -1
adb version | head -1
echo "ANDROID_HOME=$ANDROID_HOME"

flutter pub get --no-example
echo "Setup concluido. Use 'flutter run', 'flutter test', 'flutter build apk --debug'."
