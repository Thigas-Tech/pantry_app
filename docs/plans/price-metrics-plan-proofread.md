# Proofread: research/price-metrics-plan.md

Reviewer verdict: **APPROVE WITH CHANGES** (4 required changes listed below; no hard blockers).

Note on provenance: `research/price-metrics-plan.md` did not exist when the review
was requested (scratchpad was empty; no plan file anywhere on disk). Per the user's
instruction the plan was authored from scratch, grounded in the price subsystem
removed in commit 63e18998e and adapted to the current HEAD, then proof-read
against the real repo. The findings below are therefore both a review of the plan
and a checklist any real version of this plan must satisfy.

## What the plan gets right (verified against the repo)

- **Schema migration v2 -> v3 is correct.** Current `_databaseVersion = 2`
  (`lib/database/database_helper.dart`); the frozen v1 baseline (5 tables) and the
  v1->v2 step (`products.etag`, `products.payload`) must never be edited — the code
  comment says "Never edit an already-shipped step; add a new one", and the plan
  complies. Fresh installs reach v3 because `onCreate` runs `_createBaseline` then
  `_applyMigrations(db, 1, version)`. Adding an additive `if (oldVersion < 3)` step
  and bumping the version to 3 is exactly the right shape. Commit 63e18998e amended
  the v1 baseline in place only because that release had never shipped — that option
  is NOT available now.
- **No FKs on prices.barcode / inventory_id** — consistent with `PRAGMA foreign_keys
  = ON` and with the old design (prices survive cache flushes/pantry deletion).
- **Riverpod style** — hand-written `Provider`/`FutureProvider` matches every
  existing provider in `lib/providers/` (no `.g.dart` files there since the price
  removal); `flutter_riverpod >=3.1.0 <3.2.0` supports this.
- **Test feasibility** — `sqflite_common_ffi` and `mocktail` are already in
  dev_dependencies, and `test/unit/database_migration_test.dart` already demonstrates
  the v1->v2 file-based migration test pattern to copy for v2->v3. CI runs
  `flutter test --concurrency=2 test/unit` and `test/widget` on PRs.
- **SQL aggregations** — pushing SUM/AVG/COUNT into single queries in the DAO is
  sound and matches the old PriceDao (commit 438d2bb39 "single-pass price aggregates").
- **l10n gate** — plan correctly targets `app_en.arb` + `app_pt.arb` (the current
  locale set; `app_pt_BR.arb` was removed in 63e18998e) and CI fails if
  `lib/l10n/untranslated.json` != "{}".
- **Repo rules covered** — SnackbarHelper + undo for destructive delete (AGENTS.md
  rule 5), per-directory READMEs exist (lib/README.md, lib/database/README.md, ...)
  and the plan says to update them, doc comments on public APIs match repo style.

## Required changes

1. **Section 5, protobuf claim for prices is wrong — remove it.** The protobuf
   `payload` BLOB exists only on the `products` table (OFF product cache). CI runs
   `./tool/gen_protos.sh` and fails on any drift in `lib/generated` + `protos/`, so
   adding a price proto would force protos/ changes and committed generated code for
   no benefit. The "60 fps with 10k rows via off-isolate protobuf decode" claim is
   unsubstantiated and misapplies the product-cache architecture to price rows. Keep
   the SQL-aggregation performance story (that part is valid); drop the prices-payload
   column and the protobuf/fps claim.
2. **Section 3: use `ref.invalidate(xProvider)`, not `ref.invalidateSelf()`.**
   Every existing notifier does `ref.invalidate(inventoryListProvider)` /
   `..invalidate(shoppingListProvider)` (see lib/providers/inventory_provider.dart,
   shopping_list_provider.dart). Match that pattern.
3. **Section 4/6: fl_chart must be added properly; gRPC must not.** `fl_chart` is not
   in pubspec.yaml — add it, run `flutter pub get`, and commit the updated
   pubspec.lock (CI pub/gradle caches are keyed on `hashFiles('pubspec.lock')`, and the
   static job runs `flutter pub get --no-example`). `fl_chart ^1.0.0` is compatible
   with the pinned SDK (Dart ^3.11.5 / Flutter 3.41.9), so this is a process
   requirement, not a blocker. Conversely, the repo has NO gRPC runtime dependency
   (only `protobuf` + `protoc_plugin` for codegen of the product cache) and Open
   Prices is REST over the existing `http` package — keep the "repository interface
   as the seam" idea, but drop any plan to add a gRPC client. Any Open Prices token
   must live in SharedPreferences (see settings_provider.dart) and never be logged
   (AGENTS.md rule 6).
4. **Lint/CI gate compliance must be explicit in the plan.** All new code must pass
   `dart format --set-exit-if-changed`, `dart analyze --fatal-infos --fatal-warnings`
   and `dart run custom_lint` (riverpod_lint) — analysis_options.yaml enables
   very_good_analysis + strict-cast/inference/raw-types + ~150 explicit lints
   (require_trailing_commas, prefer_final_locals, always_declare_return_types,
   type_annotate_public_apis, slash_for_doc_comments, avoid_positional_boolean_parameters,
   no emoji anywhere including ARB). Also commit the regenerated
   `lib/l10n/app_localizations*.dart` after `flutter gen-l10n`.

## Minor observations (not blocking)

- Stats tab: the coming-soon placeholder was confirmed in the removal commit; wiring
  metrics there is the natural surface.
- Consider a CHANGELOG.md / version bump (currently 1.0.0+2) when the feature lands.
- `Product.source` rule (api|manual) is unaffected by this plan.

## Verdict

**APPROVE WITH CHANGES** — apply the 4 required changes above (protobuf-for-prices
removal, invalidate pattern, fl_chart lockfile + no-gRPC, explicit lint/l10n gate
compliance). Schema migration, Riverpod patterns, test feasibility, SQL performance
approach, and repo-rule coverage are all sound as written.
