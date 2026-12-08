# docs/plans/ — validated feature plans

Research plans produced by subagents (researcher + independent proofread
validator) for features of the Pantry App. They live in the repo — not in
agent scratchpads — so they survive context compaction and can be reviewed
in PRs.

## What belongs here

- `<feature>-plan.md` — the plan itself (research + design).
- `<feature>-plan-proofread.md` — the independent validator's verdict
  (APPROVE / APPROVE WITH CHANGES, with required changes listed).
- Research notes without a plan yet (e.g. `lint-analysis.md`,
  `skills-mcps-plugins.md`, `emulator-e2e-nix.md`).

## What does NOT belong here

- Code, tests, workflows — those belong in `lib/`, `test/`,
  `.github/workflows/`.
- Implemented-and-shipped plans: once a plan is fully implemented and merged,
  the feature is documented in the per-directory READMEs and `dart doc`
  comments; the plan file can stay here as historical design context.

## Current plans

- `logging-strategy-plan.md` (+ proofread) — structured redacted logging,
  breadcrumbs, rotating log file, global crash capture, diagnostics bundle.
- `feedback-impl-plan.md` (+ proofread) — in-app feedback as pre-filled
  GitHub issues, offline queue, LGPD opt-in diagnostics.
- `price-metrics-plan.md` (+ proofread) — per-store price history + metrics
  (implemented in #458).
- `monetization-plan.md` + `monetization-plan-proofread.md` — AdMob/UMP/IAP
  monetization: APPROVE WITH CHANGES (11 blocking changes: exact pins
  `in_app_purchase ^3.3.1` + `in_app_purchase_android 0.5.0` for PBL 8,
  `google_mobile_ads ^9.2.0`, `user_messaging_platform ^1.3.0`, no new CI
  secrets, local entitlement + restore, Android-only, UMP consent first).
- `receipt-reader-plan.md` (+ proofread) — NFC-e receipt QR reader with
  per-store product aliases.
- `changelog-plan.md` (+ proofread) — what's-new sheet per app version
  (implemented in #461).
- `perf-optimization-plan.md` (+ proofread), `l10n-plan-proofread.md`,
  `lint-analysis.md`, `emulator-e2e-nix.md`, `skills-mcps-plugins.md`,
  `feedback-plan-old.md` (+ proofread) — earlier research.
