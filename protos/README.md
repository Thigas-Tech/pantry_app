# protos/ — protobuf schema sources

Source of truth for the binary cache format. `product_cache.proto` defines
`CachedProduct`, stored in the `payload` BLOB column of the `products`
SQLite table and intended to be the wire format of the future gRPC backend
between the app and our own OFF proxy.

## What belongs here

- `.proto` files only. Generated Dart code goes to `lib/generated/`
  (via `tool/gen_protos.sh`, inside the Nix dev shell).

## What does NOT belong here

- Generated `.pb.dart` files — they live in `lib/generated/`.
