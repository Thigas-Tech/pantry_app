# Proofread verdict — research/feedback-plan.md

**Verdict: APPROVE WITH CHANGES** (no blockers; 6 minor corrections/notes below)

**Reviewed against:** `/home/thiago/Projects/pantry_app` @ `809481f4c` (working tree has uncommitted v3 price_entries work) and full git history.

## Verified accurate

- **Git history claims — all confirmed:**
  - `f5d33e46a` = "security: stop shipping credentials; add serverless feedback proxy (#407)" — matches "removed embedded credentials".
  - `1b9af2fff` = "chore: remove the Blaze feedback infrastructure (#409)" — deleted `functions/` (Cloud Function proxy holding PAT), dropped `FEEDBACK_PROXY_URL`/`FEEDBACK_TOKEN`, repo now Spark-only. Matches plan.
  - `83885bce4` = "chore: remove in-app GitHub feedback (#408)" — deleted `feedback_screen.dart` (enum `IssueType` with bug/feature/feedback/regression/translation — 5 values, confirmed), `github_issue_service.dart`, `device_id.dart`, `feedback_queue_dao.dart`, v11 migration, 34 ARB keys across en/pt/pt_BR. Matches plan.
  - `git show 83885bce4^` tree contains all claimed old files (`feedback_queue_dao.dart`, `v11_feedback_queue.dart`, `device_id.dart`, `github_issue_service.dart`, 4 feedback test suites). Old ARB keys `logsPrivacyNote` and `pendingFeedback` exist at `83885bce4^`. Confirmed.
- **DB version collision — none:** `database_helper.dart` has `_databaseVersion = 3`; v3 = stores + price_entries (currently uncommitted in the working tree). v4 is free. Plan's note is correct.
- **Dependencies:** `pubspec.yaml` indeed lacks `url_launcher`, `package_info_plus`, `device_info_plus`. Plan correctly says they must be added. `mocktail`, `sqflite_common_ffi`, `fake_async` already in dev_deps.
- **Code patterns:** `connectivityProvider` (StreamProvider<bool>) and `isOnlineProvider` exist as described; `SnackbarHelper` has `show`/`showError`/`showWithAction`; `logger.dart` writes straight to `developer.log` with no buffer (ring buffer addition is needed as planned); settings screen has `const Divider()` followed by the pantries `ListTile` using `MaterialPageRoute` — insertion point and navigation pattern match.
- **Lint/l10n/test gates feasible:** `analysis_options.yaml` = very_good_analysis + strict-cast/inference/raw-types + long explicit rule list + custom_lint/riverpod_lint, exactly as described. CI `ci.yml` runs `flutter gen-l10n` + fails if `untranslated.json != "{}"`, `dart format --set-exit-if-changed`, `dart analyze --fatal-infos --fatal-warnings`, `custom_lint`; `test/unit/l10n_coverage_test.dart` exists; `docs.yml` runs `dart doc` (doc comments required). Current l10n is en+pt only (pt_BR was removed) — plan correctly targets only `app_en.arb`/`app_pt.arb`.
- **Transport D (pre-filled GitHub issue URL via url_launcher):** correct approach. `https://github.com/Thigas-Tech/pantry_app/issues/new?title=...&body=...&labels=bug,from-app` with `Uri.encodeComponent` is the documented pattern; `canLaunchUrl` + `launchUrl(uri, mode: LaunchMode.externalApplication)` is the correct url_launcher ^6 API. `bug`/`enhancement` are GitHub default labels. No secrets involved — consistent with the "no secrets in app" rule and the #407/#408/#409 history. `mailto:` fallback is a sound fallback.
- **LGPD design:** sound. Opt-in per submission, toggle default OFF, explicit in-screen explanation, user reviews/edits the pre-filled body on GitHub before creating the issue (final control = art. 18), no IMEI/serial/persistent identifiers (plan explicitly excludes them; `device_info_plus` model/manufacturer/OS/version + `package_info_plus` version are non-sensitive personal data), logs treated as personal data with a privacy note, 30-day local retention, no backend. Art. 8º / art. 18 VI references are accurate.
- **Security:** plan keeps zero secrets in the app — no token, no proxy, diagnostics opt-in only. Aligned with AGENTS.md rule 6.

## Changes / corrections required

1. **Migration mechanism (accuracy fix):** the current repo has NO `lib/database/migrations/` directory — that structure was removed with #408. Migrations are inline `if (oldVersion < N)` blocks inside `_applyMigrations` in `lib/database/database_helper.dart`. Implement v4 as a new `if (oldVersion < 4) { CREATE TABLE feedback_queue ... }` block and bump `_databaseVersion` to 4 (v4 is free — confirmed). Do not recreate a `v4_feedback_queue.dart` file.
2. **`from-app` label must exist:** `bug` and `enhancement` are GitHub default labels, but `from-app` is not — `issues/new?labels=` silently ignores unknown labels. One-time manual step: create the `from-app` label in repo settings, or drop it from the mapping.
3. **AndroidManifest:** the `<queries>` block already declares the `https` VIEW intent (needed for url_launcher to a browser). Only the `mailto` intent query still needs to be added for fallback C.
4. **Queue schema is a redesign, not a literal reuse:** the old `feedback_queue` (v11) had `title/body/label/screenshot_path/retry_count/failed`; the plan's new schema (`type/title/description/include_diagnostics/sent`) is a deliberate and reasonable redesign, but note the old `deleteStaleFailures(30d)` purged `failed = 1` rows — the plan re-purposes the 30-day purge for `sent = 1` rows. Fine, just don't describe it as a verbatim recovery.
5. **mailto address:** `pantry-feedback@thigas.tech` is unverified — plan already flags it as "to confirm with thiago"; keep that as a blocking pre-implementation item for fallback C only (primary transport D doesn't depend on it).
6. **Lint details at implementation time:** `unawaited_futures` is enabled — `launchUrl`/`canLaunchUrl` must be awaited; pin `url_launcher` to ^6.x; all new public members need `///` doc comments (`dart doc` runs in CI); no emoji; all strings via ARB en+pt + `flutter gen-l10n`. Also note: no current test blocks re-adding a Settings tile (the old "does not show a send feedback tile" regression lock from #408 was removed in the later test reorg — `test/` now only has `app_smoke_test.dart` + unit tests), so the planned new `test/widget/settings_screen_test.dart` is additive.

## Blockers

None. The plan is consistent with the repo, the git history, the free-tier constraint, LGPD, and the project's quality gates.
