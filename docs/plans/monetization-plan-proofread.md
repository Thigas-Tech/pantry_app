# Proofread verdict — docs/plans/monetization-plan.md

Verdict: **APPROVE WITH CHANGES**

Method: every repo-state claim was checked against the actual files in
`/home/thiago/Projects/pantry_app` (pubspec.yaml, both workflows, AGENTS.md,
analysis_options.yaml, l10n.yaml, settings_screen.dart, config.dart,
settings_provider.dart, off_submit_service.dart, off_api_client.dart,
AndroidManifest.xml, android/app/build.gradle.kts, git history including the
removed monetization docs), and every external claim was checked against
pub.dev's package API (fetched directly), the plugin tarballs' gradle files,
developer.android.com and Play Console Help (web search, 2026-12). The
toolchain was confirmed locally: Flutter 3.41.9 / Dart 3.11.5
(`/home/thiago/.cache/pantry-app/flutter-sdk`, `flutter --version`), with
`FlutterExtension.kt` defaults compileSdk 36 / targetSdk 36 / minSdk 24.

The plan's direction is sound — the validator section already fixed the two
worst errors (BR banner eCPM is US$0.10–0.60, not 0.50–2.00; realistic revenue
at 10k mostly-BR MAU is ~US$20–80/month, not US$80–750) and the roadmap order
(compliance → IAP Pro → ads last). What remains are concrete, blocking gaps
against the real repo and the 2026 Play/pub.dev landscape, listed below.

## Required changes (blocking)

1. **Pin exact package versions compatible with Flutter 3.41.9 / Dart 3.11.5
   in `pubspec.yaml`** (`environment: sdk: ^3.11.5`):
   - `in_app_purchase: ^3.3.1` — latest is 3.3.1 (2026-09-18), requires
     sdk `^3.10.0` / flutter `>=3.38.0`: compatible. Its own dependency
     `in_app_purchase_android: ^0.5.0` resolves on this toolchain to **0.5.0**
     (2026-05-27), the last version with sdk `^3.10.0` / flutter `>=3.38.0`;
     0.5.0+1 through 0.5.5 all require Dart `^3.12.0` / Flutter `>=3.44.0` and
     are incompatible. Pin it explicitly (direct dependency or
     `dependency_overrides: in_app_purchase_android: 0.5.0`) with a comment, so
     the resolution is deliberate and not accidental. Verified from the 0.5.0
     tarball: `android/build.gradle.kts` bundles
     `com.android.billingclient:billing:8.0.0` — this satisfies Google Play's
     publishing gate (since 2026-08-31 all new apps and app updates must use
     Play Billing Library 8+; PBL 9.0.0 shipped 2026-05-19 and is the current
     major, but 8+ is what the gate requires).
   - `google_mobile_ads: ^9.2.0` — latest 9.2.0 (2026-10-21), sdk
     `>=3.10.0 <4.0.0`, flutter `>=3.38.1`: compatible. Tarball verified:
     play-services-ads 25.5.0, requires compileSdk 36 and minSdk 24 — exactly
     the repo's `flutter.compileSdkVersion` (36) and `flutter.minSdkVersion`
     (24) from Flutter 3.41.9.
   - `user_messaging_platform: ^1.3.0` — latest 1.3.0, sdk `>=2.12.0 <4.0.0`:
     compatible. This is the UMP/CMP plugin for LGPD/GDPR consent.
   - Do **not** add `purchases_flutter` (RevenueCat) in v1. Version-wise it
     would work (12.1.0 requires sdk `>=3.11.0` / flutter `>=3.41.0`,
     billingclient dimension `bc8` = PBL 8), but it introduces a third-party
     backend — LGPD "dados compartilhados com terceiros", extra Data Safety
     disclosures, privacy-policy rewrite — which contradicts the repo's
     offline-first, device-only data model (`allowBackup="false"`, local
     SQLite, PRIVACY_POLICY.md promises data never leaves the device except
     OFF). Prefer the official `in_app_purchase` path. If RevenueCat is ever
     adopted later, its public API key goes through the existing
     `--dart-define` + `String.fromEnvironment` pattern (see
     `lib/services/off_submit_service.dart`), never a CI secret.

2. **Entitlement without a backend: local cache + restore.** New
   `SettingsKeys` entry in `lib/providers/settings_provider.dart` (e.g.
   `entitlement_pro`, storing product id + purchase date + a hash of the
   `serverVerificationData`), persisted via the existing
   `sharedPreferencesProvider`. On every app launch call
   `restorePurchases()`; add a visible "Restaurar compras" tile in
   `lib/screens/settings_screen.dart` (Play requires a restore UI for
   non-consumables and subscriptions). Always call `completePurchase()` —
   Android auto-refunds uncompleted purchases after 3 days. Document the
   residual risk of client-side-only validation (rooted devices) in the
   plan; it is acceptable for v1 precisely because there is no backend.

3. **Android-first, no iOS code paths.** Gate all monetization code with
   `Platform.isAndroid` / `defaultTargetPlatform == TargetPlatform.android`;
   no `Info.plist` changes, no StoreKit code. Note: `in_app_purchase`
   transitively depends on `in_app_purchase_storekit` — that is unavoidable
   and harmless; just never write iOS-specific Dart.

4. **AndroidManifest.xml changes** (single file,
   `android/app/src/main/AndroidManifest.xml`): add
   `<uses-permission android:name="com.google.android.gms.permission.AD_ID"/>`
   (mandatory once the Google Mobile Ads SDK reads the advertising ID on
   Android 13+, and it must match the "Advertising ID: yes" answer in the
   Play Console declaration — declaring yes without the permission, or vice
   versa, is a Play Console error), plus the AdMob app ID meta-data
   `com.google.android.gms.ads.APPLICATION_ID` wired through a manifest
   placeholder (`android:value="${adMobAppId}"`) with the placeholder defined
   in `android/app/build.gradle.kts` from a gradle property/env var defaulting
   to the test app ID in debug. AdMob app/ad-unit IDs are public values
   shipped inside the binary — they must NOT become GitHub secrets; use the
   `String.fromEnvironment(...)` + `// ignore: do_not_use_environment`
   pattern from `off_submit_service.dart` for Dart-side ad unit IDs, with
   official test IDs under `kDebugMode` and production IDs in release.

5. **No new secrets in CI — hard constraint.** `.github/workflows/deploy-playstore.yml`
   already runs only on published releases (tag `vX.Y.Z` or `vX.Y.Z+N`,
   version derived from the tag, internal track) and already consumes exactly
   the three secrets `PLAY_STORE_SERVICE_ACCOUNT`, `ANDROID_KEYSTORE_BASE64`,
   `KEY_PROPERTIES_BASE64`. Monetization must add zero secrets to any
   workflow. `.github/workflows/ci.yml` gates must stay green:
   `flutter gen-l10n` with `lib/l10n/untranslated.json` == `{}` (every new
   user-visible string in `lib/l10n/app_en.arb` **and** `lib/l10n/app_pt.arb`
   only — `l10n.yaml` template is `app_en.arb`, `nullable-getter: false`),
   `./tool/gen_protos.sh` drift check, `dart format --set-exit-if-changed`,
   `dart analyze --fatal-infos --fatal-warnings` (very_good_analysis +
   strict-cast/inference/raw-types + long explicit rule list in
   `analysis_options.yaml` — do not weaken), `dart run custom_lint`
   (riverpod_lint: new providers in the repo's `NotifierProvider` style),
   unit tests in `test/unit` and widget tests in `test/widget` (mocktail;
   wrap `InAppPurchase` behind a small gateway interface so it is fakeable,
   exactly like `OffApiClient` injects `http.Client`).

6. **Consent before any ad.** `lib/services/consent_service.dart` +
   `lib/providers/consent_provider.dart`: request UMP consent info on every
   launch, show the form if required, and only initialize `google_mobile_ads`
   and load ads after consent is resolved; on consent-load failure default to
   non-personalized ads. Add an "Preferências de anúncios" tile in
   `lib/screens/settings_screen.dart` that re-opens the consent form. Update
   `PRIVACY_POLICY.md` (ads, AD_ID, Google Mobile Ads/UMP SDKs, LGPD rights) —
   it is the URL already exposed via `AppConfig.privacyPolicyUrl` from the
   Settings screen.

7. **Play Console / Data Safety items must be explicit in the plan** (they
   are Console-side, not repo-side): declare "Contains ads: yes" and
   "Advertising ID: yes" (with the AD_ID permission from change 4); target
   audience = general, not child-directed (Families policy declaration; COPPA
   then does not apply but must be declared honestly); host `app-ads.txt` at
   the **root of the developer website** declared in the Play listing (e.g.
   `https://thigas.tech/app-ads.txt` — a `github.com/.../blob/...` URL like
   the current privacy policy does NOT qualify for app-ads.txt); configure
   license testers / sandbox testing before any release; refund handling is
   done by Play (subscriptions refund window managed in Play Console — keep
   the plan's <1% refund metric); create the products per the PBL 8 model
   (monthly/yearly subscriptions with base plans; lifetime as a
   **non-consumable** one-time product).

8. **Gating must not touch existing user data.** The repo today has no pantry
   limit (`lib/providers/pantry_provider.dart` lists all inventories
   unconditionally) and no Pro/free split. The "free = core completo, ate 2
   despensas" gate needs a new enforcement point in
   `lib/screens/manage_inventories_screen.dart` / `pantry_provider.dart`
   behind a new `entitlement_provider.dart`; scanning, expiry, shopping list
   and Nutri-Score stay free, and users who already have >2 pantries must
   not lose access (grandfather them).

9. **Keep the refusal of donation SKUs, with the 2026 nuance.** Play policy
   (2026): in-app "donations" are only permitted for validated tax-exempt
   nonprofits, and Play Billing must not be used for tax-exempt donations. The
   developer is for-profit, so no donation SKUs at all — the plan already
   refuses them, keep it. A one-time "Pro vitalicio" sold as a regular
   non-consumable digital good is compliant. Play Billing is required for
   digital goods in most regions; the US Epic injunction allows alternative
   billing links, but enrolled US transactions must be reported and pay fees
   from 2026-10-01 — not worth it for a BR-focused app.

10. **Repo hygiene rules apply to every monetization PR** (AGENTS.md):
    doc comments (`///`) on all public members, no emoji anywhere including
    ARB strings, all feedback via `SnackbarHelper`, no secrets/PII in logs
    (the existing `log_redactor.dart` must also redact purchase tokens), keep
    README.md / AGENTS.md / per-directory READMEs (`lib/services/README.md`,
    `lib/providers/README.md`, `lib/screens/README.md`) / CHANGELOG.md in
    sync, and list the implemented plan in `docs/plans/README.md`.

11. **Do not revive the Firebase backup from the old removed docs.**
    `agents_docs/monetization.md` (commit c66718351, later deferred in
    6a04a2164 as issues #191–#196 and removed with the Firebase purge in
    4d95efb6b) proposed Firebase Storage backup + Google Sign-In. The current
    stack is device-only. Backup phase should be: local file export/import
    first; Google Drive only later, scoped to `drive.appdata`/`drive.file`,
    and if any sign-in is introduced, Play then requires an account-deletion
    path — add that to the plan explicitly.

## Verification notes

Repo state (all read directly):

- `pubspec.yaml`: `environment: sdk: ^3.11.5`; **no** ads/IAP/UMP/consent
  dependencies today; deps include `flutter_riverpod >=3.1.0 <3.2.0`,
  `shared_preferences ^2.2.2`, `http ^1.2.0`, mocktail/fake_async/
  sqflite_common_ffi in dev_dependencies.
- Toolchain: Flutter 3.41.9, Dart 3.11.5
  (`/home/thiago/.cache/pantry-app/flutter-sdk/bin/flutter --version`);
  `FlutterExtension.kt` in that SDK: compileSdkVersion 36, targetSdkVersion
  36, minSdkVersion 24 — matches `android/app/build.gradle.kts`
  (`compileSdk = flutter.compileSdkVersion`, etc.) and google_mobile_ads
  9.2.0's requirements.
- `.github/workflows/deploy-playstore.yml`: `on: release: types: [published]`;
  version derived from tag `vX.Y.Z(+N)`; decodes `ANDROID_KEYSTORE_BASE64` /
  `KEY_PROPERTIES_BASE64` into `android/upload-keystore.jks` /
  `android/key.properties`; runs format + `dart analyze --fatal-infos
  --fatal-warnings` + custom_lint + tests; builds release AAB; uploads to
  **internal** track with `PLAY_STORE_SERVICE_ACCOUNT`
  (`r0adkll/upload-google-play`), package `com.thigas_tech.pantry_app`.
- `.github/workflows/ci.yml`: gen-l10n + `untranslated.json` must be `{}`;
  `tool/gen_protos.sh` + `git diff --exit-code` drift gate; `dart format
  --output=none --set-exit-if-changed`; `dart analyze --fatal-infos
  --fatal-warnings lib/ test/ integration_test/`; `dart run custom_lint`;
  unit (test/unit), widget (test/widget), debug APK jobs.
- `AGENTS.md`: pre-commit/pre-push gates, very_good_analysis + strict modes,
  ARB en+pt only + gen-l10n, tests with mocktail + sqflite_common_ffi,
  `Product.source` api|manual, no emoji, SnackbarHelper, no secrets/PII in
  logs, README sync.
- `lib/config.dart`: `AppConfig` documents that credentials never live there
  and come from `--dart-define` — the exact pattern to reuse for any
  non-secret-but-build-specific ID (AdMob IDs, RevenueCat key if ever).
- `lib/services/off_submit_service.dart`: `String.fromEnvironment` +
  `// ignore: do_not_use_environment` precedent; no-op when unset.
- `lib/services/off_api_client.dart`: injectable `http.Client` constructor —
  the model for a fakeable purchase gateway.
- `lib/screens/settings_screen.dart`: current tiles (theme, language,
  notifications, pantries, whats-new, feedback, privacy policy, clear fiscal
  data) — the Pro/restore/consent tiles slot in here.
- `lib/providers/settings_provider.dart`: `SettingsKeys` + `sharedPreferencesProvider`
  — where the entitlement cache key goes.
- `android/app/src/main/AndroidManifest.xml`: INTERNET/CAMERA/POST_NOTIFICATIONS
  present; **no** AD_ID permission and no ads meta-data today; `allowBackup="false"`.
- `l10n.yaml`: template `app_en.arb`, `untranslated-messages-file:
  lib/l10n/untranslated.json`, `nullable-getter: false`; both ARB files are
  166 lines and in sync.
- Git history: `c66718351` added the deferred `agents_docs/monetization.md`
  (AdMob/UMP/IAP/Firebase — donation + subscription + Drive backup);
  `0d7bd7f1f` referenced Firebase/AdMob/IAP in AGENTS/ARCHITECTURE;
  `6a04a2164` deferred monetization issues #191–#196 "pending legal/accounting
  review"; `e548edf9c` reset to a bare counter app; `4d95efb6b` removed
  Firebase entirely. No monetization code ever shipped — nothing to rip out.

External (2026-12) facts (pub.dev API + tarballs + Google docs):

- pub.dev versions/constraints: `in_app_purchase` 3.3.1 (sdk ^3.10.0,
  flutter >=3.38.0); `in_app_purchase_android` 0.5.0 is the last with
  sdk ^3.10.0 (0.5.0+1+ need Dart ^3.12.0 / Flutter >=3.44.0); 0.5.0 bundles
  `com.android.billingclient:billing:8.0.0`. `google_mobile_ads` 9.2.0
  (sdk >=3.10.0 <4.0.0, flutter >=3.38.1, play-services-ads 25.5.0,
  compileSdk 36, minSdk 24). `user_messaging_platform` 1.3.0 (sdk <4.0.0).
  `purchases_flutter` 12.1.0 (sdk >=3.11.0, flutter >=3.41.0, bc8).
- Play Billing: PBL 9.0.0 shipped 2026-05-19 (current major, needs compileSdk
  35+); since 2026-08-31 all new apps/updates must use PBL 8+ (extension to
  2026-11-01 only for PBL 7-). PBL 8.0.0 bundled by in_app_purchase_android
  0.5.0 passes the gate.
- Play payments policy: Play Billing required for digital goods (US
  alternative-billing injunction exists but requires transaction reporting
  and fees from 2026-10-01); donations only for validated tax-exempt orgs.
- Restore: non-consumables/subscriptions require a visible restore UI;
  `restorePurchases()` re-emits them; uncompleted purchases are auto-refunded
  on Android after 3 days → always `completePurchase()`.
- Ads compliance: apps using the GMA SDK must declare "contains ads" + AD_ID
  in Data Safety, add `com.google.android.gms.permission.AD_ID` on Android
  13+, and host `app-ads.txt` at the root of the developer website in the
  store listing. UMP consent (LGPD for Brazil, GDPR for EEA) must be obtained
  before personalized ads; UMP supports forcing test geography/devices.
- RevenueCat: free up to US$2.5k MRR then ~1% — irrelevant if not adopted.

## Ordered implementation suggestion (PR-sized chunks)

1. **PR 1 — dependencies and native plumbing only, zero UI.** pubspec pins
   from change 1 (`in_app_purchase: ^3.3.1`, explicit
   `in_app_purchase_android: 0.5.0`, `user_messaging_platform: ^1.3.0`,
   `google_mobile_ads: ^9.2.0`); AndroidManifest AD_ID permission + AdMob
   app ID placeholder; `android/app/build.gradle.kts` placeholder wiring;
   `AppConfig` additions with doc comments. CI green (analyze/format/lint/
   gen-l10n/tests unchanged). Verify `flutter build apk --debug` and that the
   resolved `in_app_purchase_android` in pubspec.lock is exactly 0.5.0.
2. **PR 2 — consent first.** `consent_service.dart` + `consent_provider.dart`
   + settings tile "Preferências de anúncios" + ARB strings en+pt + unit
   tests with a fake + PRIVACY_POLICY.md update. Ads SDK stays uninitialized
   until consent resolves.
3. **PR 3 — purchase flow and entitlement cache.** Fakeable purchase gateway
   wrapping `InAppPurchase`, `entitlement_service.dart` (SharedPreferences
   cache, restore on launch), `entitlement_provider.dart`, Pro paywall screen
   (`lib/screens/pro_screen.dart`) with monthly/yearly/lifetime products and a
   "Restaurar compras" button in `settings_screen.dart`, `completePurchase()`
   on success, SnackbarHelper feedback, unit + widget tests, product IDs as
   documented constants.
4. **PR 4 — feature gating.** Pantry limit (2 free, grandfathered) in
   `manage_inventories_screen.dart` / `pantry_provider.dart`; Pro-only themes/
   widgets/stats behind `entitlement_provider.dart`; widget tests for both
   tiers.
5. **PR 5 — ads, last.** `ad_service.dart` + `ad_banner.dart` (banner only,
   no interstitials in v1; collapse on load failure; never near the FAB;
   hidden when Pro), consent-gated init, test ad units in debug. Play Console
   side (not repo): Data Safety with AD_ID, "contains ads", target audience,
   app-ads.txt on the developer-website domain, license testers, product
   setup. Ship to the internal track via the existing release-tag workflow —
   no workflow changes, no new secrets.
6. **PR 6 (separate approval, later) — backup.** Local file export/import
   first; Google Drive (`drive.appdata`/`drive.file`, OAuth verification,
   account-deletion path) only after legal/accounting review, which the old
   deferred issues #191–#196 already require.
