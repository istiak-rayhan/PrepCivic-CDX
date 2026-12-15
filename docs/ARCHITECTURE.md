# PrepCivic-CDX architecture (developer / agent onboarding)

Ship target for PrepCivic. This document is the orientation map for new developers and coding agents working in `istiak-rayhan/PrepCivic-CDX`.

For implemented fixes, remaining findings, and TestFlight checks, also read [`AUDIT.md`](../AUDIT.md) and [`SOURCE_CHANGES.md`](../SOURCE_CHANGES.md).

---

## 1. Product overview

**PrepCivic** (package `prepcivic_app`, UI title “PrepCivic France”) is a Flutter mobile app that helps candidates prepare for the **French civic / naturalization interview**.

Users practice bilingual civic questions (French + a learner language), take timed **mock exams**, track progress, and unlock unlimited practice/mocks via **lifetime non-consumable** in-app purchases.

| Item | Value |
| --- | --- |
| App / store name | PrepCivic |
| Repo | `PrepCivic-CDX` (audited fork; independently maintained) |
| Package name | `prepcivic_app` |
| Version (source) | `1.0.0+10` (`pubspec.yaml`) |
| Bundle / application ID | `com.torcdigital.prepcivique` (Android + iOS) |
| Firebase project | `prep-civic` |
| Primary markets | France (+ multilingual learners) |

CDX keeps PrepCivic’s Firebase, RevenueCat, and store identifiers so Codemagic can ship updates to the **existing** store listing. It is not a greenfield rebrand.

---

## 2. Tech stack

| Layer | Choice |
| --- | --- |
| Framework | Flutter / Dart SDK `>=3.10.0 <4.0.0`, Material 3 |
| UI | `google_fonts`, Cupertino icons, `introduction_screen` |
| i18n | `easy_localization` → `assets/translations/*.json` |
| Local practice DB | `sqflite` (+ `path`, `csv`, `crypto`) |
| Auth / cloud | Firebase Auth (email/password), Cloud Firestore |
| Purchases | RevenueCat (`purchases_flutter`) |
| Prefs / share | `shared_preferences`, `share_plus`, `url_launcher` |
| Declared, lightly used | `provider`, `package_info_plus` (not the app state spine) |
| Platforms | **Android + iOS** are real targets. `web/`, `linux/`, `macos/`, `windows/` are stock scaffolds; Firebase options throw off Android/iOS; `main.dart` uses `dart:io` `Platform` |

iOS deployment target: **15.0**. Android `applicationId`: `com.torcdigital.prepcivique`.

---

## 3. Repo layout / directory map

```
lib/
  main.dart                 # Firebase + RevenueCat + EasyLocalization bootstrap
  auth_wrapper.dart         # Session gate → onboarding / login / MainScreen
  firebase_options.dart     # FlutterFire options for project prep-civic
  config/theme.dart         # AppTheme (defined; MaterialApp still uses default ThemeData)
  models/question_model.dart
  services/                 # Access, quiz, practice, billing (prefer changing here)
    purchase_service.dart   # RC ↔ tier map; identity; currentTier; Firestore mirror
    billing_client.dart     # Injectable Purchases facade (tests inject fakes)
    session_repository.dart # Auth stream + guest pref + tier()
    quiz_repository.dart    # Mock gate + bundled bank + attempt recording
    bundled_quiz_bank.dart  # Offline mock questions from assets/mock_test/
    practice_repository.dart# Language + free/smart practice selection
    database_helper.dart    # SQLite seed, practice queries, account-scoped DBs
    database_service.dart   # Module helpers / score helpers / uniqueQuestions
    account_deletion_service.dart
    question_csv.dart, question_text.dart, encryption_service.dart, …
  screens/
    onboarding/   splash → intro → language → package picker
    auth/         login, register
    dashboard/    home_tab, profile_tab (+ unused course/quiz/dashboard screens)
    practice/     category grid + practice quiz
    quiz/         mock exam + results (+ unused mock_test_topics)
    premium/      RevenueCat paywall
    settings/     settings + language settings
    stats/        history
    home/         unused legacy HomeScreen (still has upload UI)
assets/
  {fr,en,ar,bn,ur,ps}/q_*.csv   # Practice bank per language
  mock_test/*.csv               # French-only mock bank (bundled)
  translations/{fr,en,ar,bn,ur,ps}.json
  fonts/, icon/
test/regression_test.dart
tools/                          # asset / translation / SQL audit scripts
AUDIT.md, SOURCE_CHANGES.md, ASSET_AUDIT.json, TRANSLATION_MATCH_AUDIT.json
android/, ios/                  # shipping targets
```

No `.github/` workflows and **no Firestore rules / Cloud Functions** in this repo.

---

## 4. Architecture and layers

Dependencies point inward: **screens → repositories/services → Firebase / SQLite / RevenueCat**.

There is no `provider`-driven global store for entitlements. Access is resolved through services.

### 4.1 PurchaseService (access source of truth)

File: `lib/services/purchase_service.dart`

- Maps RC **package IDs** → **entitlement IDs** → app **tiers**.
- `ensureIdentity()` serializes `Purchases.logIn(uid)` / `logOut` so parallel screens cannot race identity.
- `currentTier()` reads **RevenueCat** entitlements (with a short in-memory cache of tiers previously verified by RC in this process). **Firestore alone cannot grant paid access.**
- `mirrorTier()` merge-writes `users/{uid}.subscription_tier` after purchase/restore (best-effort).

### 4.2 BillingClient

File: `lib/services/billing_client.dart`

Thin injectable façade over RevenueCat (`offerings`, `purchase`, `restore`, `mirror`). Production uses `RevenueCatBillingClient`; regression tests inject fakes — do not call the store SDK directly from new test code.

### 4.3 SessionRepository

File: `lib/services/session_repository.dart`

- Auth identity stream (`SessionIdentity` with `emailVerified`).
- Guest flag from SharedPreferences `isGuest`.
- `tier()` → `PurchaseService.currentTier()`.

`AuthWrapper` is the only session entry after splash: unverified email → login; no user and not guest → onboarding; else → `MainScreen(userPackage: tier)`.

### 4.4 QuizRepository

File: `lib/services/quiz_repository.dart` (`LocalQuizRepository`)

- Owns the **mock exam gate** (`QuizAccess.needsPremium`).
- Loads mock questions from **`BundledQuizBank`** (not Firestore `questions`).
- Records free-attempt / bonus consumption **on submit only** (prefs + Firestore merge). Guests use prefs key `guest_free_mock_used`.

### 4.5 PracticeRepository

File: `lib/services/practice_repository.dart`

- Language from prefs `selectedLanguage`, default **`fr`**.
- Tier from RC.
- Free → fixed 10 questions; paid → smart 10 (least-seen / unmastered / session exclusion).

### 4.6 DatabaseHelper / DatabaseService

- Practice content seeded from CSVs into **account-scoped** SQLite files:
  - Guest: `prep_civic_guest_v2.db`
  - Signed-in: `prep_civic_user_<sha256(uid)>.db`
- Legacy unattributed `prep_civic_v10.db` is archived, not auto-imported.
- Shared in-flight open prevents concurrent seed races.

### 4.7 Screens

Keep screens thin. Prefer changing gates and product maps in services, not hardcoding tier strings in widgets.

---

## 5. Main user flows

```
SplashScreen
  └─ open SQLite (~3s splash) → AuthWrapper
       ├─ unverified Firebase user     → LoginScreen
       ├─ no user && !isGuest          → OnboardingScreen
       │     → LanguageScreen → PackageScreen
       │           ├─ free → isGuest=true → MainScreen(free)
       │           └─ paid intent → RegisterScreen (tier stays free until purchase)
       └─ verified user OR guest       → MainScreen(userPackage: RC tier)
```

**Main shell** (`MainScreen`): four-tab `IndexedStack`

| Index | Tab | Content |
| --- | --- | --- |
| 0 | Home | `HomeTab` — start mock, progress sync |
| 1 | Courses | `CategorySelectionScreen` — practice categories |
| 2 | Exam | Live `QuizScreen(isMockExam: true)` embedded in IndexedStack |
| 3 | Profile | `ProfileTab` — share → bonus mocks, settings entry |

- Upsell timer (~5 min) runs while RC tier is `free`.
- Home “Start” **pushes** a separate `QuizScreen` route (does not own the premium gate).
- Exam tab / pushed quiz: **QuizRepository.access** owns the gate; paywall is `SubscriptionScreen`.
- Finish mock → `Navigator.push` `ResultScreen` (quiz stays under); restart / dashboard callbacks keep the shell intact.

**Practice:** pick category → free fixed-10 or paid smart pool → bilingual display via `QuestionText`.

**Paywall:** load current RC offering → match packages by **exact** `pkg_*` identifiers → purchase requires expected entitlement → `mirrorTier` → pop success.

---

## 6. Features list

- Multilingual **practice** across six civic categories (SQLite).
- Timed **mock exam** (40 questions, French bundled bank, ~45 min timer).
- One **free mock** for free/guest users; **bonus mocks** via profile share (every 5 shares → +1).
- Lifetime plans: 2/4-year card, 10-year card, Nationalité (same content unlock today).
- Purchase + **restore**; guest anonymous RC purchasers can keep paid access.
- Email/password Auth with **email verification** gate.
- Account-scoped local progress; cloud sync of scores/progress when signed in.
- Account deletion with password reauth + known subcollection cleanup.
- Six UI locales with French fallback.

---

## 7. Data

### 7.1 Practice bank (SQLite)

Seeded from `assets/{lang}/q_*.csv`. French source counts (~854 questions):

| Category (DB name) | File | ~Count |
| --- | --- | ---: |
| La République | `q_republic.csv` | 149 |
| Histoire | `q_history.csv` | 223 |
| Valeurs | `q_values.csv` | 125 |
| Situations | `q_situations.csv` | 113 |
| Société | `q_society.csv` | 70 |
| Institutions | `q_institutions.csv` | 174 |

CSV shape: `type,text,placeholder,is_correct,level` — a `question` row followed by `answer` rows. Non-French cells often use `French [translation]` (also parentheses); parsers support both.

Tables: `questions`, `options`, `user_progress` (seen / correct / mastered), `results`.

### 7.2 Mock bank (bundled assets)

`BundledQuizBank` loads six French-only CSVs under `assets/mock_test/`, dedupes stems, shuffles a 40-question session. **No guest Firestore `questions` permission required.**

### 7.3 Firestore user docs

Collection `users/{uid}` (client-written; **rules not in repo**):

| Field | Role |
| --- | --- |
| `subscription_tier` | Mirror of access: `free` \| `2_years` \| `10_years` \| `nationality` — **not** the live SoT |
| `packageId` | Onboarding intent / display; **spelling may diverge** from tier (see gaps) |
| `has_taken_free_mock` | Free mock used |
| `bonus_mocks` | Extra free mocks |
| `share_count` | Share counter |
| `name`, `email`, `role` | Profile |

Subcollections used by the app: `mock_scores`, `progress`, `results`.

### 7.4 Prefs

`isGuest`, `selectedLanguage`, account-scoped mock attempt keys (`guest_free_mock_used`, `mock_used_<uid>`, `mock_bonus_<uid>`), plus EasyLocalization’s own locale storage.

---

## 8. Entitlements / RevenueCat / App Store product map

**Canonical access tiers:** `free` | `2_years` | `10_years` | `nationality`.

Paid = any of the three paid tiers. Today **all three unlock the same** practice + unlimited mocks (packaging/price only). Do not invent per-tier content filters without product confirmation.

### ID layers (do not conflate)

| Layer | IDs | Matched by |
| --- | --- | --- |
| ASC / Play **store product ID** | `prep_2_4_year`, `prep_10_year`, `prep_nationality` | StoreKit / Play Billing |
| RC Product store identifier | must equal `prep_*` | RevenueCat Products |
| RC **package** ID (Flutter matches this) | `pkg_2_4_year`, `pkg_10_year`, `pkg_nationality` | `subscription_screen.dart`, `PurchaseService.packageEntitlements` |
| RC **entitlement** | `access_basic`, `access_pro`, `access_max` | `tierFromEntitlements` |
| App tier / Firestore mirror | `2_years`, `10_years`, `nationality` | gates, `mirrorTier` |

```
ASC / store ID       RC product (store id)   RC package ID      Entitlement     App tier
prep_2_4_year   →    prep_2_4_year      →    pkg_2_4_year  →   access_basic →  2_years
prep_10_year    →    prep_10_year       →    pkg_10_year   →   access_pro   →  10_years
prep_nationality→    prep_nationality   →    pkg_nationality→  access_max   →  nationality
```

Products are **Non-Consumable** (lifetime). Offering marked **Current** in RevenueCat must contain the three `pkg_*` packages.

**Forbidden / obsolete gate strings:** do not use `paid`, `essai_gratuit`, splash hardcode `citizenship`, or invent new tier names in access checks. Onboarding picker still uses profile labels `2_year` / `10_year` / `citizenship` — those are **not** StoreKit IDs and are **not** canonical access tiers.

---

## 9. Firebase project and Auth

| Check | Detail |
| --- | --- |
| Project ID | `prep-civic` |
| Messaging sender | `568564833537` |
| Android Dart options | Aligned with `android/app/google-services.json` |
| iOS Dart options | Same project; bundle `com.torcdigital.prepcivique` |
| `GoogleService-Info.plist` | Often absent in tree; relies on Dart options / CI inject |
| Auth | Email/password; unverified users sent back to login |
| Guest | Prefs `isGuest`; logout / delete must clear it |

Do not reintroduce a second Firebase project ID on Android Dart options.

---

## 10. i18n / languages

Supported locales in `main.dart`: **fr, bn, ar, ur, ps, en**. Fallback locale: **fr** (`useFallbackTranslations: true`).

- UI strings: `assets/translations/{locale}.json` via `.tr()`.
- Practice content: per-language CSV columns / wrappers; missing translations fall back to French rather than pairing the wrong stem.
- RTL: Arabic, Urdu, Pashto.
- Bundled fonts: Poppins + Hind Siliguri (offline quiz/results).
- Known content gap: **Pashto Values** is short vs French (see §14). Onboarding copy still says “Bengali & French” even though six languages ship.

---

## 11. How to run locally

```sh
flutter pub get
flutter run          # device / emulator
flutter analyze
flutter test
```

Android Play billing validation needs a **Google Play** system image + license-tester account (e.g. AVD named `PrepCivic_Play` in prior docs). Google APIs–only images return `BILLING_UNAVAILABLE`.

iOS: macOS + Xcode, open `ios/Runner.xcworkspace`, pods if needed, signing via your team / Codemagic. Deployment target 15.0.

---

## 12. Testing

Primary suite: **`test/regression_test.dart`**.

Covers (among other cases): practice review/continuation, offerings empty/error/retry, store price display, purchase cancel / missing entitlement, restore, CSV parse, duplicate filtering, account DB isolation, deletion ordering, bundled mock bank, mock access free/paid/bonus, Firebase Android options alignment. Purchases are **simulated** via injected `BillingClient` — not live Apple/Google transactions.

Also useful:

```sh
python tools/verify_selection_sql.py
python tools/audit_assets.py
dart run tools/audit_translation_matching.dart
flutter build apk --debug
```

See `AUDIT.md`, `TEST_RESULTS.txt`, `ANALYSIS.txt`, `BUILD_RESULTS.txt` for last recorded local validation notes. **No CI workflows** in-repo yet.

---

## 13. Store / Codemagic / IAP notes (high level)

- Build with existing Codemagic signing for bundle `com.torcdigital.prepcivique`. Bump build number **above** latest App Store Connect build; source `+10` is not uniqueness proof.
- Keep signing secrets in Codemagic — not in Git.
- RC public SDK keys live in `main.dart` (normal for RC; still treat as environment-specific).
- If TestFlight paywall shows **“Could not load plans…”** / **Unavailable**: usually ASC IAP metadata incomplete, first IAPs not attached to a version, or RC `current` offering missing exact `pkg_*` packages — **not** a reason to rename ASC products to `pkg_*`. Prefer fixing ASC + RC to match code.
- Legal URLs: paywall may use `prepcivic.com`; Settings may use `torcdigital.fr` — confirm before store review.

---

## 14. Known gaps / gotchas

| Topic | Status / note |
| --- | --- |
| Live iOS purchase proof | Still required on device / TestFlight |
| Firestore rules / server entitlements | **Not in repo**; clients can write mirror fields if rules are loose. App correctly refuses to *grant* paid from Firestore alone |
| Pashto Values content | ~112 vs French 125; mismatched stems — see `TRANSLATION_MATCH_AUDIT.json` |
| Package picker spelling | Still `2_year` / `10_year` / `citizenship` vs canonical `2_years` / `10_years` / `nationality` |
| `packageId` after purchase | `mirrorTier` writes `subscription_tier` only (not always `packageId`) |
| IndexedStack Exam tab | Cold start builds a live `QuizScreen` (loads bundled mock bank) |
| Quiz post-paywall bridge | May set a local non-canonical `'premium'` access string briefly |
| Dead screens | `HomeScreen` upload UI, `DashboardScreen`, `CourseTab`, `QuizTab`, `MockTestTopicsScreen`, `DebugCheckScreen` unused on live nav |
| No CI | No `.github/` workflows |
| Settings version footer | May hardcode `v1.0.0` while pubspec is `1.0.0+10` |
| `AppTheme` | Defined but `MaterialApp` uses default blue `ThemeData` |
| EncryptionService | Documented no-op / passthrough |
| DB init time | Can be slow on cold seed (~tens of seconds on some emulators) |

---

## 15. Conventions for agents and developers

1. **RevenueCat is the access source of truth.** Gates must use `PurchaseService.currentTier()` / repository `tier()`, not invent tiers from splash, raw `packageId`, or Firestore alone.
2. **Do not invent tier names** or reintroduce `paid` / `essai_gratuit` / hardcoded `citizenship` in access checks.
3. **Change gates in services** (`PurchaseService`, `QuizRepository`, `PracticeRepository`, `SessionRepository`), not by scattering string compares across screens.
4. **Keep the RC package ↔ entitlement ↔ tier map exact** (`pkg_*` / `access_*` / `2_years`…). If dashboards differ, fix the map from evidence — never guess by price or array order.
5. **Store product IDs are `prep_*`.** Do not “fix” Unavailable plans by renaming ASC to `pkg_*` unless also rebuilding RC + code deliberately.
6. **Mock questions come from the bundled bank.** Do not reintroduce a guest dependency on Firestore `questions` for mocks.
7. **Bonus mocks decrement once**, on quiz submit via `QuizRepository.record` — never also on Home Start.
8. **Register** always writes `subscription_tier: 'free'`; paid intent belongs in `packageId` until a real purchase/restore.
9. **Logout / leave guest** must clear `isGuest`.
10. **Docs-only or logic PRs should stay focused** — do not mix unrelated refactors with entitlement or store fixes.
11. Prefer extending `test/regression_test.dart` (with injectable billing) when changing purchase, gate, CSV, or session behavior.
12. When unsure of ship status, trust `AUDIT.md` + this file over older overview docs that describe pre-CDX bugs as current.

---

## Quick links

| Doc | Purpose |
| --- | --- |
| [`README.md`](../README.md) | Clone / run / Codemagic pointers |
| [`AUDIT.md`](../AUDIT.md) | Fixes, remaining findings, acceptance checks |
| [`SOURCE_CHANGES.md`](../SOURCE_CHANGES.md) | Delta vs original ZIP |
| `TRANSLATION_MATCH_AUDIT.json` | Content mismatch inventory |
| `ASSET_AUDIT.json` | Stem / key audit |
