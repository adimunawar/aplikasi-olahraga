# Workout Coach

**A Flutter home-workout app built around structured training, guided exercise sessions, and explainable progression.**

Workout Coach helps people plan and complete workouts at home, record set-level performance, and understand what to do next. It is also an engineering portfolio project demonstrating Flutter application architecture, local-first data handling, workout-domain logic, and automated quality workflows.

> **Project status:** Active portfolio project — not yet production-ready. Android is the primary development and verification target. Some product, persistence, and platform gaps remain; see [known limitations](#known-limitations) and the [delivery status](docs/PRODUCT_SCOPE_AND_STATUS.md).

## Product at a glance

- **Platform:** Flutter / Dart, Android-focused
- **Product focus:** Home workouts, beginner-friendly guidance, training consistency
- **State management:** Riverpod 2.x
- **Navigation:** GoRouter
- **Local data:** SQLite on native platforms
- **Remote catalog:** Supabase
- **Media:** Remote exercise video with image fallback
- **Quality:** Flutter analyze, automated tests, GitHub Actions

## What the app does

| Experience | Current implementation |
|---|---|
| Personalized onboarding | Collects fitness goals, experience, body profile, equipment, limitations, schedule, and preferred duration |
| Program planning | Generates a workout plan from supported predefined templates |
| Exercise library | Browse exercises and view instructions, target muscles, tips, and common mistakes |
| Guided workout | Record sets, reps or duration, RIR-related inputs, and rest periods |
| Session recovery | Persist and restore an in-progress workout with previously recorded sets |
| Training progression | Apply deterministic rules to suggest progress, maintain, regress, recover, or reassess |
| Workout summary | Present session results and explain progression decisions |
| Progress tracking | Provide workout history and body/progress views; some analytics still need data-correctness hardening |

Feature presence does not imply every edge case or platform has been fully verified. The [product delivery checklist](docs/PRODUCT_SCOPE_AND_STATUS.md) records implemented, partial, and future work.

## Engineering highlights

### Feature-first, layered structure

The application separates presentation, application orchestration, domain rules, and data access. The intended dependency direction is:

```text
Presentation (screens, widgets)
        ↓
Riverpod controllers / application services
        ↓
Domain models, rules, repository contracts
        ↓
Data repositories and data sources
        ↓
SQLite (local) / Supabase (remote catalog)
```

This is a pragmatic architecture rather than a claim that every legacy feature has been fully migrated. Known exceptions and refactoring targets are documented in [ARCHITECTURE.md](ARCHITECTURE.md).

### Local-first workout data

- SQLite is the native persistence baseline for profile, workout, and progress records.
- The exercise catalog is remotely managed through Supabase and cached locally when available.
- Workout sessions and set-level records are persisted locally so an in-progress session can be recovered.
- Personal Cloud Sync is guarded by authenticated-account eligibility and explicit consent. A complete end-to-end sync journey and durable retry/outbox behavior are not yet verified.

### Explainable progression rules

The progression engine is implemented as deterministic domain logic rather than widget-level calculations. It evaluates recorded performance and safety-related inputs to produce outcomes such as progress, maintain, regress, recover, or reassess. The decision and its reason can be presented in the workout-summary flow.

### Engineering quality

- Unit and widget tests for selected program, progression, workout-session, and UI behavior.
- GitHub Actions for formatting/analyzer and automated test validation on configured pull requests.
- Android staging build and distribution workflow configuration.
- Repository guidance covering architecture, security, testing, contribution, and release operations.

## Screenshots and product walkthrough

A visual walkthrough is being prepared. The repository currently contains character and exercise assets, but not a verified set of current in-app screenshots. Screenshots should be captured from the running build rather than using mockups that could misrepresent the implementation.

Recommended walkthrough:
1. Onboarding and plan creation.
2. Home screen and active program.
3. Exercise detail and movement guidance.
4. Active workout, set recording, and rest timer.
5. Workout completion and progression explanation.
6. Progress history.

## Tech stack

| Area | Technology |
|---|---|
| App framework | Flutter / Dart |
| State management | Riverpod 2.x |
| Routing | GoRouter |
| Local persistence | SQLite / sqflite |
| Remote backend | Supabase |
| Video | video_player |
| Preferences | shared_preferences |
| Localization | slang (Indonesian and English) |
| Monitoring | Firebase Crashlytics and Analytics (optional runtime integration) |
| CI/CD | GitHub Actions, Firebase App Distribution |

## Run locally

### Prerequisites

- Flutter **3.50.0** (the version pinned by the current CI workflow)
- Dart SDK compatible with `pubspec.yaml` (`^3.13.7`)
- Android Studio and Android SDK
- JDK 17 for Android builds
- Supabase project configuration for remote exercise-catalog functionality
- Android `google-services.json` for build paths that apply the Google Services Gradle plugin

### Install dependencies

```bash
flutter pub get
```

### Configure Supabase

The app accepts these Dart defines:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

A publishable/anon key is a client key, not a server secret. Authorization must be enforced through database grants and Row Level Security (RLS). **Never put a Supabase service-role or secret key in the Flutter app.**

### Configure Firebase for Android

Obtain the correct `google-services.json` for this app from Firebase and place it at:

```text
android/app/google-services.json
```

Keep this file out of Git. See [Firebase setup](docs/FIREBASE_SETUP.md).

### Run

```bash
flutter run
```

For toolchain details, platform caveats, and environment setup, see [Development Setup](docs/DEVELOPMENT.md).

## Quality checks

Run the following commands before opening a pull request:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

The current CI workflow runs analysis and tests. Coverage is uploaded as an artifact; the repository does **not** currently enforce a minimum coverage percentage.

## Known limitations

The project is intentionally transparent about unfinished work:

- Some progress and analytics paths still contain sample/fallback values that must be removed before presenting those metrics as real user activity.
- SQLite upgrades exist through schema version 3, but migration handling still needs hardening: a compatibility helper suppresses errors and one schema check runs outside the versioned upgrade flow.
- Some screens still access concrete repositories or the database singleton directly.
- First-install exercise-catalog behavior needs a fully tested recovery path when the local cache is empty and the network is unavailable.
- Cloud Sync has account and consent guards, but a complete authentication journey and durable retry/outbox mechanism are not yet verified.
- Exercise media caching and guaranteed offline video playback are not implemented as a complete bounded-cache feature.
- Android is the established CI/distribution target. iOS, Web, and desktop production support should not be assumed without platform-specific verification.

See [ARCHITECTURE.md](ARCHITECTURE.md) and [Product Scope & Delivery Status](docs/PRODUCT_SCOPE_AND_STATUS.md) for details and priorities.

## Documentation

| Document | What it covers |
|---|---|
| [Architecture](ARCHITECTURE.md) | Layer boundaries, data flow, current debt |
| [Product scope & delivery status](docs/PRODUCT_SCOPE_AND_STATUS.md) | Implemented features, partial work, and roadmap |
| [Development setup](docs/DEVELOPMENT.md) | Toolchain, configuration, and local run |
| [Testing](docs/TESTING.md) | Test strategy and CI quality checks |
| [Data & synchronization](docs/DATA_AND_SYNC.md) | Local data, catalog cache, and Cloud Sync |
| [Security](SECURITY.md) | Vulnerability reporting and security requirements |
| [Repository security](docs/REPOSITORY_SECURITY.md) | RLS, secrets, and branch protection |
| [Release](docs/RELEASE.md) | Android build, signing, and distribution |
| [Portfolio case study](docs/PORTFOLIO_CASE_STUDY.md) | Product problem, technical decisions, and honest project scope |

## About this project

Workout Coach is maintained by [Adi Munawar](https://github.com/adimunawar), a Flutter developer. The project is used to demonstrate product thinking and practical engineering decisions through a real application codebase.

