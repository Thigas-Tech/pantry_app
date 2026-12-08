# Proofread — research/logging-strategy-plan.md

**Verdict: APPROVE WITH CHANGES** (no blockers; 6 changes/corrections listed below)

Repo verified at `/home/thiago/Projects/pantry_app` (Flutter SDK 3.41.9 per `.dart_tool/version`, Dart `^3.11.5`). Plan located at scratchpad `research/logging-strategy-plan.md` (this session's scratchpad was empty; the file was recovered from a prior session's scratchpad under `~/.vibe/logs/...`).

## 1. Repo facts — CONFIRMED

- `lib/utils/logger.dart`: ring buffer `logBuffer` with `logBufferMaxEntries = 50` (cap of 50 exists today, plan correct), W/E only, `logMessage/logInfo/logWarning/logError` via `dart:developer`. `logMessage`, `logBuffer`, `addToLogBuffer` have **zero callers outside logger.dart** (grep over lib/test/integration_test) — safe to refactor.
- `lib/main.dart`: no `FlutterError.onError`, no `PlatformDispatcher.onError`, only `try { ... } on Exception catch` around startup. Plan correct.
- Feedback queue: `_databaseVersion = 4` in `database_helper.dart` with "Migrated schema to version 4 (feedback_queue)"; `FeedbackReport` has `diagnostics TEXT?`, `status pending/sent/failed`, `attempts`, and `label` getter mapping bug→bug, feature→enhancement, other→from-app. Plan correct. No feedback screen exists (`lib/screens/` has none) — "UI ainda não existe" correct.
- `connectivity_provider.dart` exists as described (StreamProvider<bool> + one-shot `isOnlineProvider`).
- Dependencies: `package_info_plus`, `device_info_plus ^11`, `path_provider ^2.1.5`, `shared_preferences`, `http`, `sqflite` all in pubspec; `path_provider_platform_interface`, `mocktail`, `sqflite_common_ffi` in dev_dependencies. **"No new dependency needed" is TRUE.**
- `off_api_client.dart` logs only status codes / Retry-After / barcode (good); free-text search is logged at `off_api_client.dart:169` (`logError("OFF search for '$query' failed", ...)`) — PII risk confirmed.
- Secrets: `off_submit_service.dart` reads `OFF_USER_ID`/`OFF_PASSWORD` via `const String.fromEnvironment(...)` with `// ignore: do_not_use_environment` (the `do_not_use_environment` lint IS active in analysis_options.yaml). Plan's `--dart-define` pattern matches; note it is dart-define, not OS env vars.

## 2. Flutter 3.41 / package facts — web-verified

- `FlutterError.onError` (framework callbacks: build/layout/paint/gesture) vs `PlatformDispatcher.instance.onError` (uncaught async/platform errors, incl. platform-channel `invokeMethod` failures, which do NOT go to `FlutterError.onError`): plan's characterization is **correct** for Flutter 3.x/3.41. Root-zone uncaught async errors are routed to `PlatformDispatcher.onError`; `runZonedGuarded` is a valid belt-and-braces for child zones/timers (on web `PlatformDispatcher.onError` has caveats, irrelevant here — Android-only). Returning `true` marks the error handled. `FlutterError.presentError(details)` preserves default console/logcat output. All as the plan states.
- `AppLifecycleListener` exists (since Flutter 3.13) with `onStateChange(ValueChanged<AppLifecycleState>)`, `onPause/onResume/onInactive/onHide/onShow/onDetach/onRestart/onExitRequested` — usable in 3.41. Plan correct.
- `NavigatorObserver` via `MaterialApp.navigatorObservers` with `didPush/didPop/didReplace` and `route.settings.name` — plan correct; `app.dart` currently has no observers, so adding one is a real change, not a conflict.
- `device_info_plus` AndroidDeviceInfo (v11): **does NOT expose IMEI, serial, androidId, GAID, MAC** — `androidId` was removed in v4.1.0 and `serialNumber` was added then removed again (breaking refactor #3663); current fields are Build-derived (`brand`, `model`, `manufacturer`, `device`, `version.release`, `version.sdkInt`, `isPhysicalDevice`, …). Plan's never-list is enforceable and the allowlist approach is right.
- `path_provider.getApplicationDocumentsDirectory()` — fine on Android; testable via `path_provider_platform_interface` (already a dev dep).
- LGPD citations check out against Lei 13.709/2018: art. 7º I (consentimento), art. 7º IX (interesse legítimo), art. 8º §5º (revogação a qualquer momento), art. 6º III (transparência), art. 9º (dados sensíveis), art. 33 (transferência internacional). Accurate.

## 3. Lint / feasibility analysis (trying to break the plan)

- `avoid_print` — plan uses `dart:developer.log` only. OK.
- `avoid_catching_errors` (explicit in repo options AND in very_good_analysis 7.0.0) — the `runZonedGuarded` onError callback is not a catch clause, OK; implementations must use `on Exception catch` (as current main.dart does), never `on Error catch`.
- `public_member_api_docs` + `directives_ordering` (both in very_good_analysis 7.0.0, verified in pub cache) — every new public class/method in logger.dart, diagnostics_service.dart, log_redactor.dart, diagnostics_bundle.dart needs doc comments; the plan's code snippets omit them. Must be added.
- `prefer_final_locals` — ring buffer / breadcrumb lists as `final` fields, OK; no conflict with mutability of the list itself.
- `exhaustive_cases` — extending `LogLevel` to `{debug, info, warning, error, fatal}` forces updating the switch in `logMessage`. Internal only, fine.
- `unawaited_futures`, `cancel_subscriptions`, `close_sinks` — the async log-file write queue and `AppLifecycleListener` need tracked futures and `dispose()`. Feasible.
- `do_not_use_environment` — any future `--dart-define` secret (DSN) needs the same `// ignore:` comment pattern already used in off_submit_service.dart.
- **BREAKING CHANGE the plan misses:** current `logError(String, [Object? error, StackTrace? stackTrace])` uses *positional* optional params and is called positionally at 5 sites: `main.dart:27`, `services/notification_service.dart:32`, `services/off_api_client.dart:119` and `:169`, `services/changelog_service.dart:60`. Switching to `logError(msg, {tag, error, stackTrace})` named params breaks all 5. Either keep positional optionals or update every call site — the plan must say which.
- File rotation (512 KB x 3 files, async queue, lifecycle flush): moderate complexity, real value in release; testable with `path_provider_platform_interface`. Acceptable, but keep it to one active file + 2 rotations as planned; don't gold-plate.
- Test feasibility: redactor + structured logger are pure Dart (trivial unit tests, "isca" bait-string tests as planned); log file writer testable via path_provider_platform_interface; DAO tests via sqflite_common_ffi; main.dart global handlers are hard to unit test — save/restore `FlutterError.onError` and `PlatformDispatcher.instance.onError` in setUp/tearDown to avoid cross-test leakage, and cover wiring via the existing widget smoke test pattern (`test/widget/app_smoke_test.dart`).
- Global mutable handlers note: setting `PlatformDispatcher.instance.onError` affects the whole test process; widget tests must restore defaults.

## 4. Inaccuracies in the plan's "current state" table (minor)

- The free-text search log `OFF search for '$query'` is in **`off_api_client.dart:169`**, not `off_submit_service.dart` (which only logs barcodes/status/credential-missing warnings). Fix the attribution; the PII risk conclusion stands.
- "OFF_USER_ID/OFF_PASSWORD lidos de variáveis de ambiente" — they come from `--dart-define` (`String.fromEnvironment`), not OS environment variables. Section 2 already says `--dart-define`; align section 1.

## 5. Changes required before implementation

1. Decide `logError` signature: keep positional `[Object? error, StackTrace? stackTrace]` (zero call-site churn) or migrate to named and update all 5 existing call sites (main.dart, notification_service.dart, off_api_client.dart x2, changelog_service.dart). State the choice explicitly.
2. Correct the current-state table: the `$query` search log lives in `off_api_client.dart`, and credentials come from `--dart-define`, not env vars.
3. Add doc comments on ALL new public members (`public_member_api_docs`) and keep `directives_ordering` in new files — plan snippets omit these and `dart analyze --fatal-infos` will fail without them.
4. Implementation rules to bake in: never `on Error catch` (`avoid_catching_errors`); `final` buffers (`prefer_final_locals`); track/await file-writer futures (`unawaited_futures`); dispose the `AppLifecycleListener` (`close_sinks`); `// ignore: do_not_use_environment` for any future `--dart-define` secret.
5. Tests: save/restore `FlutterError.onError` and `PlatformDispatcher.instance.onError` in setUp/tearDown of any test that touches global handlers; cover handler wiring through a widget test rather than unit tests.
6. Keep the diagnostics bundle on an explicit allowlist (plan already does) — device_info_plus v11 physically cannot supply IMEI/serial/androidId, which makes the "never include" rule enforceable rather than aspirational.

## 6. What the plan gets right (validated)

- Global capture design (FlutterError.onError + PlatformDispatcher.onError + runZonedGuarded) matches Flutter 3.41 behavior; Android-only makes the web caveat moot; in-app capture is indeed the only reliable release channel (no third-party logcat on API 16+).
- Privacy posture: no new deps, no secrets in repo, opt-in-only diagnostics with preview, LGPD article citations accurate, Sentry deferral justified for an offline-first app with no backend.
- logBuffer cap of 50 exists today; raising to 200 structured entries + 100 breadcrumbs is reasonable.
- Existing base (feedback_queue v4, FeedbackReport.diagnostics, label mapping, connectivity provider) matches the plan's starting point.

**Bottom line: APPROVE WITH CHANGES** — implement after applying the 6 items in section 5; no blockers found.
