# PrepCivic 2.0 – Architecture

PrepCivic prepares candidates for the French civic exam (carte de séjour pluriannuelle, carte de résident, naturalisation).
The app ships to Google Play and the App Store from this repository (bundle/package `com.torcdigital.prepcivique`).

Design source of truth: Figma file `TjFGYlCPTF2SWCpDBHtJ5a` (light + dark screens, components, tokens, brand).
User journey + architecture diagrams: FigJam `aS9r4jkxXVpMoAbCi4JXFb`.

## Layers

```
lib/
  main.dart              bootstrap → ProviderScope → EasyLocalization → PrepCivicApp
  app/                   composition root
    bootstrap.dart       Firebase, RevenueCat, SharedPreferences, localisation init
    app.dart             MaterialApp.router (light/dark theme, locale)
    router.dart          go_router: routes, 5-tab StatefulShellRoute, redirect guard (redirectFor)
    routes.dart          every path in one place
    session.dart         SessionController: identity → status (signedOut / verifyEmail / ready) + AccessTier
    settings.dart        SettingsController: theme, translation language, goal, exam date (SharedPreferences)
    providers.dart       repository providers (override in tests)
    config.dart          URLs, support email, feature flags (socialSignInEnabled)
  core/
    theme/               AppColors (light/dark), AppTypography, tokens (Space, Radii, Elevations, Motion)
    widgets/             design system (import core/widgets/ui.dart)
    l10n/                AppLanguage list, ModuleAssetLoader
  data/
    db/                  DatabaseHelper (SQLite per account), DatabaseService (Firestore question/score helpers)
    content/             CSV parsing, bilingual text extraction, bundled mock bank
    billing/             PurchaseService (RevenueCat identity + tier), BillingClient abstraction
    account/             AccountDeletionService (reauth → data → identity)
    repositories/        Session, Auth, Practice, Quiz (mock access), Profile, Stats
    models/              AccessTier, Topic + ExamRules + ExamGoal, ExamAttempt, QuestionModel
  features/<feature>/    screens + controllers per section (onboarding, auth, home, practice, exam,
                         progress, premium, profile, settings, shell)
```

Rules
- Features depend on `core` and `data` through providers; they never import another feature's internals
  (navigation goes through `Routes`).
- Paid access comes **only** from RevenueCat (`SessionState.tier`). Firestore `subscription_tier` is a mirror.
- Every colour/size comes from tokens; light and dark are both first-class; RTL for ar/ur/ps.

## Session and navigation

`SessionController` listens to `FirebaseAuth.userChanges()` and resolves:

| Situation | Status | Route |
|---|---|---|
| first resolution pending / failed | loading / error | `/splash` (retry on error) |
| no user, not guest | signedOut | `/welcome/language` (first launch) or `/auth` |
| user with unverified email | verifyEmail | `/auth/verify` (polls, resend with cooldown) |
| verified user or guest | ready | tabs; guests may still open `/auth/*` to convert |

A generation counter prevents a slow RevenueCat lookup from restoring a signed-out account.
`redirectFor` is a pure function covered by unit tests.

## Data

- Practice bank: six French CSVs in `assets/fr` plus translations in `assets/{en,ar,ur,ps,bn}`, seeded into SQLite on
  first open in one batch. Translations are matched by French prefix, never by row number.
- One SQLite file per account (sha256 of UID) and one for guests; guest progress is merged into a new account on sign-up.
- Schema v3 adds `bookmarks`, `exam_attempts`, `exam_answers` (full review history) and indexes.
- Mock exams: six bundled CSVs in `assets/mock_test`, de-duplicated, 40 questions balanced across themes.
- Cloud: Firestore `users/{uid}` (profile, goal, exam date, share/bonus counters), `progress`, `results`, `mock_scores`.
  Sync merges with MAX and never lowers local counters.

## Purchases (RevenueCat)

| Package | Entitlement | Tier |
|---|---|---|
| `pkg_2_4_year` | `access_basic` | `2_years` |
| `pkg_10_year` | `access_pro` | `10_years` |
| `pkg_nationality` | `access_max` | `nationality` |

Lifetime non-consumables. Identity is serialized (`PurchaseService.ensureIdentity`) before offerings, purchase and restore.
See AUDIT.md for the verified behaviours that must not regress.

## Localisation

`assets/translations/<lang>.json` holds legacy keys; new strings live per feature in
`assets/translations/modules/<feature>/<lang>.json` and are merged at load by `ModuleAssetLoader`.
Languages: fr (fallback), en, ar, ur, ps, bn. Question text always stays French (LTR).

## Testing

- `test/unit` – data regressions (CSV, translations, tiers, DB naming, deletion order, Firebase config, mock bank)
- `test/app` – session controller, redirect rules, app flow smoke tests
- `test/features/<feature>` – widget tests with in-memory fakes (`test/support/fakes.dart`, `pump_app.dart`)
- `python tools/verify_selection_sql.py` – runs the production selection/merge SQL against the real question bank

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
python tools/verify_selection_sql.py
```

## Releasing

- Codemagic builds iOS/Android; set a build number above the latest store build.
- App icon masters: `assets/brand/app_icon.png` (+ Android adaptive foreground); regenerate with
  `dart run flutter_launcher_icons`.
- Enabling Sign in with Apple/Google: configure providers in Firebase, add the Apple capability and Google reversed
  client ID, add the packages, then flip `AppConfig.socialSignInEnabled` (Apple is mandatory if Google is offered).
