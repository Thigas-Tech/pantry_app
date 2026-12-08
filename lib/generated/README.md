# lib/generated/ — generated code (do not edit by hand)

Protobuf Dart classes generated from `protos/*.proto` by
`tool/gen_protos.sh` (runs `protoc` + `protoc-gen-dart` from the Nix dev
shell). Regenerate with:

```bash
nix develop .#ci --command ./tool/gen_protos.sh
```

CI regenerates these files and fails the build if they drift from the
`.proto` sources. Hand edits here are always overwritten.
