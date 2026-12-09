# test/fakes/ — reusable test doubles

Hand-written fakes for gateway abstractions (`PurchaseGateway`, `ConsentGateway`, `AdGateway`, ...), used by widget tests via `ProviderScope` overrides. Prefer a fake here over a mocktail mock when several tests share the same behavior.

## What does NOT belong here

- One-off mocks (use mocktail inline in `test/unit/`), fixtures (`test/fixtures/`).
