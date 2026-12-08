# Proofread verdict — research/feedback-impl-plan.md

Verdict: **APPROVE WITH CHANGES**

Method: every repo-state claim was checked against the actual files in
`/home/thiago/Projects/pantry_app`; every external claim was checked against
GitHub Docs, pub.dev (url_launcher), RFC 6068, android.dev and the LGPD text
(web search + direct fetch of the two GitHub Docs pages). The plan was
actively attacked to try to prove it wrong; the findings below are the deltas.

## Repo-state claims — CONFIRMED

| Plan claim | Repo evidence | Result |
|---|---|---|
| Schema v4 already has `feedback_queue`; reuse it, no v5 | `database_helper.dart`: `_databaseVersion = 4`; `oldVersion < 4` migration creates `feedback_queue(id, type, title, description, diagnostics, status DEFAULT 'pending', attempts DEFAULT 0, created_at)` | CONFIRMED — reusing v4 is correct; bumping to v5 would be wrong/unnecessary |
| `FeedbackQueueDao` has enqueue/pending/listAll/updateStatus/delete | `feedback_queue_dao.dart` has exactly these methods | CONFIRMED, with one gap (below) |
| Connectivity providers exist | `connectivity_provider.dart`: `connectivityProvider` (StreamProvider<bool>), `isOnlineProvider` (FutureProvider<bool>), `connectionCheckerProvider` | CONFIRMED |
| `logBuffer` ring buffer (50 W/E entries) for diagnostics | `logger.dart`: `logBuffer`, `logBufferMaxEntries = 50`, only warning/error lines added | CONFIRMED |
| `url_launcher`, `device_info_plus`, `package_info_plus` already in pubspec | `pubspec.yaml`: `url_launcher: ^6.3.1`, `device_info_plus: ^11.0.0`, `package_info_plus: ^8.0.0`; dev: `mocktail ^1.0.5`, `sqflite_common_ffi ^2.3.3` | CONFIRMED — no dependency changes needed |
| Manifest already has `<queries>` for VIEW/https and VIEW/mailto + INTERNET | `android/app/src/main/AndroidManifest.xml` lines with `<queries><intent><action VIEW/><data scheme https|mailto/>` and `INTERNET` permission | CONFIRMED — no manifest change needed |
| Settings screen has no feedback entry yet | `settings_screen.dart` has theme/language/notifications/pantries/whats-new only | CONFIRMED — plan correctly adds a tile |
| Repo is `Thigas-Tech/pantry_app` | `git remote -v` → `git@github.com:Thigas-Tech/pantry_app.git` | CONFIRMED — issue base URL correct |
| Lint/i18n constraints | `analysis_options.yaml` = very_good_analysis + strict-cast/inference/raw-types + long explicit rule list + custom_lint/riverpod_lint; `l10n.yaml` `nullable-getter: false`, `untranslated-messages-file`; AGENTS.md rules (ARB en+pt + gen-l10n, tests w/ mocktail + sqflite_common_ffi, no emoji, SnackbarHelper, no PII in logs) | CONFIRMED — plan's section 5 matches |
| Riverpod style | `flutter_riverpod >=3.1.0 <3.2.0`, `riverpod_lint >=3.1.0 <3.1.1`; existing providers use plain `Provider`/`FutureProvider`/`StreamProvider` (see `connectivity_provider.dart`, `changelog_provider.dart`) | CONFIRMED — plan's "plain Provider style" matches repo convention |
| Test feasibility | `test/unit/price_entry_dao_test.dart` already runs `DatabaseHelper(databaseFactory: databaseFactoryFfi, inMemory: true)`; `off_api_client_test.dart` mocks `http.Client` with mocktail | CONFIRMED feasible; widget tests additionally need a url_launcher method-channel mock (`TestDefaultBinaryMessengerBinding...setMockMethodCallHandler`) — plan says so |

## External claims — VERIFIED, with corrections a naive plan would have gotten wrong

1. **GitHub `issues/new` query params** — GitHub Docs ("Creating an issue",
   fetched directly): supported params include `title`, `body`, `labels`,
   `assignees`, `projects`, `milestone`, `template`. CONFIRMED.
2. **`labels=` fails for unprivileged users — worse than "ignored": 404.** Docs
   state verbatim: "You must have the proper permissions for any action to use
   the equivalent query parameter. For example, you must have permission to add
   a label to an issue to use the `labels` query parameter... if you don't have
   the proper permissions, the URL will return a `404 Not Found` error page."
   Since app users have only read access on `Thigas-Tech/pantry_app`, a plan
   using `labels=bug` would 404. **Change applied in plan:** labels come from
   issue-form YAML frontmatter (`labels: ["bug", "from-app"]` in
   `.github/ISSUE_TEMPLATE/*.yml`), selected via `?template=...yml&title=&body=`;
   per "Syntax for issue forms" (fetched), form labels are auto-applied on
   submit and nonexistent labels are silently skipped. `FeedbackReport.label`
   is therefore only for parity, not for the URL.
3. **414 URI Too Long is real and GitHub documents it**: same Docs page — "If
   you create a URL that exceeds the server limit, the URL will return a
   `414 URI Too Long` error page"; nginx-class default request line is 8 KB.
   **Change applied in plan:** cap total URL well under 8 KB, body ~6000 chars,
   truncate diagnostics first.
4. **url_launcher API** — pub.dev docs: `launchUrl(Uri, {LaunchMode launchMode})`,
   `canLaunchUrl(Uri)`, `LaunchMode.externalApplication` opens the default
   browser; platforms fall back if the mode is unsupported; and "canLaunchUrl
   can return false even if launchUrl would work... better to use launchUrl
   directly and handle failure". **Change applied in plan:** try/catch
   `launchUrl(..., LaunchMode.externalApplication)` instead of gating on
   `canLaunchUrl`.
5. **Android package visibility** — android.dev + pub.dev: on Android 11+
   `canLaunchUrl`/`launchUrl` for a scheme need a matching `<queries>` intent;
   the manifest already declares VIEW/https and VIEW/mailto. CONFIRMED, no
   change needed.
6. **mailto encoding** — RFC 6068: `&` separates header fields, so `&` inside
   values must be percent-encoded (`%26`); body line breaks are CRLF (`%0D%0A`);
   non-ASCII UTF-8 percent-encoded. `Uri.encodeComponent` covers all of this.
   CONFIRMED as planned.
7. **LGPD (Lei 13.709/2018)** — Art. 7º, I (consent as a legal basis), Art. 8º
   (consent in writing or by another means demonstrating the titular's will — a
   tappable checkbox qualifies), Art. 6º, III (data minimization), Art. 11º
   (sensitive data), Art. 46 (security measures for stored data). Diagnostics
   (device model + logs) are personal data → opt-in checkbox off by default is
   the correct design; AGENTS.md rule 6 (no PII in logs) aligns. CONFIRMED.
8. **ICU plural in ARB** — gen-l10n supports `{count, plural, =0{...} one{...}
   other{...}}` but requires `@key` metadata declaring the placeholder; current
   `app_en.arb`/`app_pt.arb` use only simple `{product}` placeholders (no
   plurals yet), and `untranslated-messages-file` makes CI fail on missing pt
   keys. Plan must add the `@` metadata and complete pt translations.
   CONFIRMED with that caveat.

## Attempts to prove the plan wrong — what survived

- **Lint conflicts**: none found. The plan's constraints (unawaited_futures,
  use_build_context_synchronously, prefer_final_locals, doc comments, no emoji)
  all come straight from `analysis_options.yaml`/AGENTS.md; riverpod usage
  matches existing providers, so riverpod_lint should stay quiet.
- **"Reuse v4" challenged**: correct — the v4 migration is already shipped code
  and AGENTS-style migration rules say never edit a shipped step; a v5 bump
  would add nothing.
- **DAO gap found**: `FeedbackQueueDao.pending()` filters `status = 'pending'`
  only, so a report marked `'failed'` would never be retried if the provider
  only drains `pending()`. **CHANGE REQUIRED:** either add a `retryable()`
  query (`status IN ('pending','failed')`) or filter `listAll()` in the
  provider. (Noted in the plan's section 1; implementation must handle it.)
- **Minor**: `enqueue()` returns the report without status/attempts (defaults
  apply) — harmless. `FeedbackReport.label` is unused on the URL path now that
  labels move to YAML forms — keep only if used elsewhere, else delete to
  avoid dead code under `--fatal-infos`.
- **Tests**: feasible as described; DAO tests via sqflite_common_ffi in-memory
  are proven by the existing `price_entry_dao_test.dart`; URL builder should be
  a pure function for easy unit tests; widget test needs the url_launcher
  method-channel mock as the plan states.

## Changes required before implementation (summary)

1. Never put `labels=` in the issues/new URL (404 for unprivileged users) —
   use `.github/ISSUE_TEMPLATE/*.yml` forms with `labels:` frontmatter +
   `?template=&title=&body=`.
2. Cap the URL (~8 KB hard ceiling; keep body ≤ ~6000 chars, truncate
   diagnostics first) to avoid GitHub's documented 414.
3. Launch via `launchUrl(uri, LaunchMode.externalApplication)` in try/catch;
   use `canLaunchUrl` only as an optional pre-check, never as a gate.
4. Retry must cover both `'pending'` and `'failed'` (DAO `pending()` gap —
   add a query or filter in the provider).
5. Diagnostics only behind the explicit LGPD consent checkbox (Art. 7º I +
   Art. 8º; minimize per Art. 6º III; no PII per AGENTS.md rule 6); logBuffer
   already holds only W/E lines.
6. ARB: add en+pt keys incl. `@` placeholder metadata for any ICU plural;
   run `flutter gen-l10n`; keep no-emoji and SnackbarHelper rules.
7. No changes to `pubspec.yaml`, `AndroidManifest.xml`, or the v4 schema.

Blockers: none. Verdict: **APPROVE WITH CHANGES** (changes 1–7 above; 1–4 are
already reflected in the drafted plan, 5–7 are implementation reminders).
