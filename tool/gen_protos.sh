#!/usr/bin/env sh
# Regenerates the Dart protobuf classes from protos/*.proto into
# lib/generated/. Requires the Nix dev shell (protoc + dart on PATH):
#   nix develop .#ci --command ./tool/gen_protos.sh
set -eu

cd "$(dirname "$0")/.."

mkdir -p lib/generated

# protoc-gen-dart ships as a bash script inside the protoc_plugin dev
# dependency, but /bin/bash does not exist in the pure Nix shell. Build a
# temporary wrapper whose shebang points at the Nix dart binary and invoke
# the plugin's Dart entrypoint directly.
WRAPPER="$(mktemp)"
trap 'rm -f "$WRAPPER"' EXIT
{
  printf '#!%s\n' "$(command -v bash)"
  # Run the plugin through the project's package config so
  # package:protoc_plugin resolves (it is a dev dependency).
  printf 'exec %s run protoc_plugin:protoc_plugin -c "$@"\n' "$(command -v dart)"
} > "$WRAPPER"
chmod +x "$WRAPPER"

protoc \
  --plugin=protoc-gen-dart="$WRAPPER" \
  --dart_out=lib/generated \
  --proto_path=protos \
  protos/*.proto

echo "Generated protobuf Dart classes in lib/generated/"
