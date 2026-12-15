# PrepCivic audit and fixes

Prepared 7 October 2026. The original ZIP is unchanged. This folder contains the corrected source. No production Firebase, RevenueCat, or store settings/data have been changed.

## Launch status

The reported practice-review defect and several related code defects have been corrected and tested locally. Purchase loading, restoration, entitlement handling, and error recovery have been corrected in code. **Successful iOS store purchases are not yet verified**, and this is not an App Store launch approval. Windows cannot build or run the iOS target; a signed build on macOS and a real-device TestFlight test remain necessary.

## Confirmed defects corrected

| Area | Cause in supplied code | Result after changes |
|---|---|---|
| Answer review | Button only dismissed the completion sheet | Review opens at question 1 with saved selections and correct answers; answers cannot be changed or scored again |
| Paid continuation | Button dismissed sheet without fetching another set | Loads another session and resets its question index, score, and selections |
| Completion navigation | Used bottom-sheet context after dismissing the sheet | Uses separate sheet and screen contexts for navigation |
| Account safety | Shared local history; destructive deletion before reauthentication | Separate account/guest databases, archived legacy data, password reauthentication and known-data cleanup |
| Settings and layout | Language selection restarted onboarding; payment footer could overflow | Correct settings picker and fully scrollable paywall |
| Package loading | Exceptions and empty offerings were hidden; unavailable packages looked purchasable with hardcoded prices | Clear localized failure/unavailable states, retry, disabled unavailable plans and payment button, genuine store-formatted prices |
| Purchase completion | Missing expected entitlement silently did nothing | Explicit pending-access guidance; purchase cancellation is handled without an error alert |
| Restoration | Returned success without updating the access tier used by quizzes | Uses highest active entitlement and attempts a Firestore mirror; practice/mock access also reads RevenueCat |
| Guest paid access | Practice/mock access depended on having a Firebase user document | RevenueCat entitlements also grant access to anonymous purchasers |
| Account identity | RevenueCat was never connected to Firebase identity | Serialized identity synchronization before access lookup, offering retrieval, purchase, and restore; account change guards on purchase results |
| Mock gate | Home and quiz used different gates and could both decrement a bonus | Quiz owns the gate; bonus is consumed only at submission; guest free attempt tracked locally |
| Mock results | Replaced the quiz route, then restarted its disposed state | Keeps quiz alive beneath results; restart resets it, dashboard callback handles a tab versus a pushed quiz |
| Question repetition | Random selection ignored exposure count; duplicated CSV stems had distinct IDs | Selects least-seen unmastered canonical stems, excludes previous session IDs until a pass is exhausted; mastery stats count canonical stems |
| Cloud duplication | Production dashboard could upload the full question bank with random IDs repeatedly | Removed uploader and filters duplicate/invalid cloud question records when reading; no existing cloud records were deleted |
| Bilingual text | Only supported square-bracket wrappers; Bengali/Arabic/Urdu used parentheses | Supports both wrappers, nested parentheses, numeric translations and French-only suppression |
| Translation alignment | Matched translated files by row number | Matches French question/answer prefixes; missing translations fall back to French rather than attaching another question's translation |
| Pashto History | Invalid CSV quoting swallowed later records with the standard CSV parser | Normalized quoting without changing CSV field values; all 223 question blocks parse |
| Missing UI labels | Completion keys absent from every locale; other UI keys missing | Added missing labels and billing messages across all six locales and enabled fallback translations |
| Bengali picker | Bengali commented out despite bundled Bengali content | Restored in supported locales and both language pickers |
| Fonts | Quiz/results fetched their fonts at runtime when not cached | Bundled the existing font variants and licenses for offline rendering |
| SQLite initialization | Concurrent screen loads could open/seed the database concurrently | Shares one in-flight database initialization; v2 content refresh preserves question IDs, results and progress |
| Firebase Android | Dart project `prepcivic` conflicted with native Android `google-services.json`; native Android and iOS both use `prep-civic` | Android Dart options now match the supplied native app's exact Firebase configuration |
| iOS native setup | Deployment target 13 conflicted with installed Firebase pod minimum 15; CocoaPods scaffold missing | Targets iOS 15, restores Flutter's standard Podfile and xcconfig includes; still needs macOS validation |
| Android tooling | Kotlin 2.2.0 below installed Flutter's supported minimum | Updates to Kotlin 2.2.20; debug APK compiles |

Local databases are now isolated by Firebase account UID, with a separate guest database. The old shared `prep_civic_v10.db` remains untouched as an archive. Its rows have no account owner, so they are **not automatically imported** into any account. Users may initially see fresh local progress; existing account-owned cloud records are imported during HomeTab sync. Stable question hashes are retained. Test upgrade/account switching on a real device before release. Cloud sync merges results rather than erasing unsynced local scores and does not decrease local progress counters.

Free practice retains the original fixed-ten-question demo policy. Paid practice avoids previously seen questions until a pass is exhausted; later repetition of unmastered questions is intentional.

## Required purchase configuration evidence

The source expects the **current RevenueCat offering** to contain these exact package identifiers. These are RevenueCat package IDs, distinct from Apple/Google product IDs.

| RevenueCat package ID | Active entitlement required | App access tier |
|---|---|---|
| `pkg_2_4_year` | `access_basic` | `2_years` |
| `pkg_10_year` | `access_pro` | `10_years` |
| `pkg_nationality` | `access_max` | `nationality` |

The iOS bundle ID is `com.torcdigital.prepcivique`. The source contains an Apple public SDK key, but the ZIP cannot prove it belongs to the intended RevenueCat iOS app or that Apple returns its products.

The supplied screenshots already confirm the bundle ID, matching product IDs (`prep_2_4_year`, `prep_10_year`, `prep_nationality`), the three offering packages with iOS/Android products, and entitlement identifiers. Apple lists all three as **Non-Consumable**, **Prepare for Submission**. The Paid Apps agreement, bank and tax records show Active. These products are lifetime one-time purchases. RevenueCat's earlier Missing Metadata display and Apple's draft status alone do not establish why a TestFlight device returns no products; sandbox testing does not require App Review approval. See [Apple sandbox troubleshooting](https://developer.apple.com/documentation/technotes/tn3186-troubleshooting-in-app-purchases-availability-in-the-sandbox).

A live TestFlight test and device log from the updated code are still needed to establish any remaining remote configuration cause. The masked Apple SDK key cannot be compared with the source. The screenshot of offering details does not prove which offering is current, and the validated App Store Connect import key does not independently verify the in-app purchase key. No more dashboards are needed to continue code work.

Do not guess package assignments from prices or array order. If the dashboard IDs differ, correct the exact mapping using that evidence. Empty offerings can come from RevenueCat/store configuration, so this code patch alone cannot establish the remote root cause. See [RevenueCat's official troubleshooting guide](https://www.revenuecat.com/docs/offerings/troubleshooting-offerings) and [customer identity documentation](https://www.revenuecat.com/docs/customers/user-ids).

## Remaining audit findings requiring follow-up

- **Translation-content gaps:** Pashto Values contains 112 questions versus 125 French questions and largely uses a different bank: 114 French stems and 345 option cells have no exact Pashto match. The app now omits those translations safely. Some other language cells also have mismatched prefixes. `TRANSLATION_MATCH_AUDIT.json` lists them. Correct translated content or a reviewed stable-ID mapping is needed; translations have not been invented.
- **Account deletion:** now reauthenticates with the password before deleting anything, deletes the three known user subcollections in batches, removes that account’s local database, then removes profile/Auth identity. Wrong passwords cannot delete data. Network failures may leave partial cleanup and should be retried. A trusted backend is still needed for guaranteed complete deletion, unknown collections, queued writes, legacy unattributed data, and any RevenueCat customer records; none was supplied. Deleting the app account does not refund a lifetime purchase.
- **Local history upgrade:** account isolation is fixed; attribution of old shared history remains unknown. The archived database is preserved rather than guessing an owner.
- **Backend access control:** client code writes `subscription_tier`, bonus counters, and progress. Firestore rules and any RevenueCat webhooks/functions were not included, so server enforcement cannot be audited. Paid access should be verified server-side for protected server resources; the client now grants access only from RevenueCat (with a per-account in-memory cache of previously returned entitlements during an outage); Firestore mirrors cannot grant paid access.
- **Curriculum distinctions:** all three active paid tiers currently use the same practice selection and mock pool. The onboarding profile is separate from paid access. Confirm the intended differences before adding tier-specific content filters.
- **Curriculum wording:** Apple confirms the lifetime non-consumable model. The third plan is Nationalité (naturalization), while the spoken request mentioned permanent residency. Its content distinction needs owner confirmation.
- **Secondary UX:** some legacy screens contain French-only strings; the settings FAQ has no content/route. These should be reviewed before claiming complete language and UX coverage.
- **Release operations:** store dashboards, production rules, signing, receipt validation/restore-transfer settings, refund/revocation behavior, purchase accessibility on every device, and iOS database migration still need live validation. No release was uploaded.

## Validation

- 36 Flutter regression tests pass, including full ten-question review and continuation, empty/unknown offerings, retry, real store price display, cancellation, missing entitlement, restoration, CSV parsing, duplicate filtering, local account naming/isolation, deletion ordering and small-screen enlarged-text payment controls. Purchases are simulated through an injected billing client; these are not Apple transactions.
- 26 checks execute the app's selection SQL in SQLite against all six supplied French categories (854 source questions). They verify within-session uniqueness, previous-session exclusion, least-seen priority and mastered-question exclusion, and preservation of local progress against stale cloud snapshots.
- Static analysis: no errors or warnings; informational lint/deprecation suggestions remain. See `ANALYSIS.txt`.
- Android debug build succeeds. See `BUILD_RESULTS.txt`.
- `ASSET_AUDIT.json` reports 33 repeated French stems within their categories (821 distinct stems), no malformed French answer blocks, and no missing UI keys under the audit script's literal-key scan.
- Native iOS build and live purchase validation are **not performed**.

Run the checks from this project folder:

```text
flutter pub get
flutter test
dart analyze
python tools/verify_selection_sql.py
python tools/audit_assets.py
dart run tools/audit_translation_matching.dart
flutter build apk --debug
```

On macOS, use the same project, run `flutter pub get`, install the iOS pods if required, open `ios/Runner.xcworkspace`, use your existing signing configuration, and build a new TestFlight build with an unused build number. Use a build number greater than the latest build in App Store Connect; the current source `+10` is not a guarantee of uniqueness. Existing store releases are unchanged.

TestFlight acceptance checks: complete ten free practice questions, review forward/back without score changes; buy each plan with a sandbox tester; confirm the expected entitlement and paid practice/mock access; restart the app; restore after reinstall; test cancellation and network failures; test login/logout and a second account; check all six languages including RTL layouts and missing-translation fallbacks.

## Android emulator runtime verification

The updated debug build was installed and launched successfully on the existing `melovibe` emulator. Firebase fetched 854 cloud questions and RevenueCat returned the expected product identifiers. Purchasable product retrieval failed with `BILLING_UNAVAILABLE`: this emulator has `PlayStore.enabled = no` and uses a Google APIs system image. It cannot validate Google Play purchases. This Android emulator result does not establish the cause of the separate iOS/TestFlight purchase problem.

## Independent CDX repository

This audited source is maintained separately as `PrepCivic-CDX`. The original app source/ZIP and original GitHub repository are not modified by creation of this copy. Application/store identifiers remain unchanged so Codemagic can build updates for the existing PrepCivic app.

## CDX refinement after reviewing PrepCivic_app (8 October 2026)

Compared against `PrepCivic_app` commit `30673a7e75eb8c4c64b4cba3b8d043a759847b63`. Its Android Firebase project correction was already present in CDX and is now covered by a test against the native configuration. Its additional Android OAuth client field on iOS is not required by this app’s email/password authentication and was not copied.

The useful startup intent is implemented through one shared session gate: no hardcoded citizenship/paid label, verified accounts restore their exact RevenueCat tier, returning guests retain purchased access, unverified accounts return to login, failures support retry, and an old lookup cannot reinstate an account after logout. Successful login clears guest mode. Profile access/stats refresh on returning to the profile tab. Paid mock preparation no longer waits for an unrelated free-attempt profile read.

CDX keeps the single-pop restart/dashboard behavior; the other repository’s double-pop navigation was not imported. The result page scrolls on short screens and safely handles an empty score denominator. Billing-not-allowed errors now explain device/account store availability rather than suggesting only a network failure.

Source version is now `1.0.0+10`. Codemagic must still assign a unique build number greater than the latest build actually uploaded to App Store Connect. No Apple product settings, signing, production rules or store releases were changed. Missing translated content and backend findings above remain open; local improvements are not a claim of complete App Store readiness.


## Mock exam and Google Play emulator correction (8 October 2026)

The failing mock requests logged Firestore `permission-denied`. Practice used local data, but mock questions depended on the cloud collection. Mock exams now load and validate the six existing bundled mock-bank CSVs, filter repeated French stems, shuffle a 40-question session, and retain the free/paid attempt gate. Account-scoped local attempt state remains available when the profile cannot be read; this is a client fallback, not server enforcement. Cloud rules still need a separate backend audit. Dashboard routes explicitly identify mock exams so changing the interface language cannot misclassify them.

Five added tests cover the real bundled bank, malformed answer blocks, mock startup, retry recovery, and free/paid/bonus access. All 36 regression tests and 26 SQL checks pass. The mock pool remains French, matching the supplied mock bank; multilingual practice is unchanged.

The new `PrepCivic_Play` emulator uses the official API 35 Google Play system image. ADB confirms a genuine `Phonesky.apk` Play Store (version 41.3.25), unlike the old emulator's LicenseChecker stub. Google account login alone does not add Play billing to a Google APIs-only image. Live billing still requires signing into this Play Store with a Google Play license tester account; no transaction has been verified or store release uploaded. See [Android AVD setup](https://developer.android.com/studio/run/managing-avds) and [Google Play Billing testing](https://developer.android.com/google/play/billing/test).

Android version code 10 was installed successfully on `PrepCivic_Play` (`emulator-5556`). The old emulator had been closed by installation time; its data was not cleared. Play Store sign-in and live billing checks are left for the account owner.


## Latest Android runtime test and release source

The owner-tested Google Play emulator session loaded 784 distinct bundled mock questions twice and reported a successful Firebase score save. In the later session, Google Play billing connected with country code BD and RevenueCat built offerings containing all three expected products, with store prices BDT 4,900 / 6,500 / 8,100. Earlier billing-unavailable messages predated that successful session. No app crash or Firestore permission-denied error was observed in the later captured session. A completed purchase/restore and native iOS build remain unverified. Database initialization took about 24 seconds on this emulator and needs performance investigation.

The release source is `istiak-rayhan/PrepCivic-CDX`, branch `main`. New commits use the main GitHub account's noreply identity. Historical commits keep their original authors. Git commit attribution does not determine Codemagic repository access or build queue scheduling. Use an unused build number greater than the latest App Store Connect build before upload.


## PrepCivic 2.0 redesign (15 December 2026)

Branch `v2/redesign`. The audited services were kept and moved to `lib/data/`; every screen was rebuilt from the Figma
design. Behaviours verified above were ported into the new screens and their tests were ported too (121 tests pass,
26 SQL checks pass, analysis has no errors or warnings).

Changes relevant to this audit:
- Session gate moved from `AuthWrapper` to `SessionController` + router redirect; the same rules are tested
  (exact tier restore, paid guest, unverified account held on verify-email, late lookup cannot restore a signed-out account, retry).
  Unverified accounts are now kept signed in on a verify screen (resend, polling) instead of being signed out.
- Database v3: one-batch seeding (fixes the ~24 s first launch), indexes, `bookmarks`, `exam_attempts`, `exam_answers`;
  option rows are loaded with one query per set. Guest progress is merged into a new account at sign-up.
- Mock exams: 40 questions balanced across the six themes, wall-clock timer, answers hidden until submit, attempt and
  per-question answers stored locally for review. Pass mark 32/40 (80 %), confirmed by the owner.
- Paywall: same RevenueCat rules (package IDs only, store prices, entitlement check, account-change guard, restore);
  copy no longer implies different content per tier.
- Invite rewards are recorded only when the share sheet reports a completed share.
- Account deletion and logout unchanged in substance; deletion maps errors and states nothing was deleted on a wrong password.

Still open:
- Sign in with Apple / Google: UI is ready behind `AppConfig.socialSignInEnabled`; needs Firebase/Apple configuration and
  the sign-in implementation.
- Answer explanations: the content does not exist in the CSVs; the UI shows the correct answer instead.
- Translation gaps listed earlier (Pashto Values) remain content work.
- Device validation (iOS TestFlight, Android release, purchases, RTL on device) still required before release.
