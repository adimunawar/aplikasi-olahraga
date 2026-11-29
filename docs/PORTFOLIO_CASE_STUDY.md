# Workout Coach — Portfolio Case Study

> **Purpose:** A client-facing overview of the product and engineering work demonstrated by this repository.  
> **Status:** Active portfolio project; not a claim of production readiness.

## Project summary

Workout Coach is a Flutter application for people who want to train at home with a structured plan, clear exercise guidance, and a way to record and understand their training performance.

The project combines user onboarding, workout-program generation from predefined templates, an exercise catalog, guided workout sessions, local persistence, and deterministic progression rules.

**Repository:** [github.com/adimunawar/aplikasi-olahraga](https://github.com/adimunawar/aplikasi-olahraga)

## The problem

People starting or returning to home workouts often face three practical questions:

1. What should I train today?
2. How do I perform each exercise and record the session?
3. How do I know whether to increase, maintain, or reduce the next training demand?

Workout Coach explores a guided flow that connects those questions instead of treating an exercise list, timer, and progress chart as unrelated features.

## Product approach

The application is organized around a workout lifecycle:

1. **Understand the user** — collect goals, experience, equipment, limitations, schedule, and preferred session duration.
2. **Prepare a plan** — select from supported workout templates and show a plan preview.
3. **Guide the session** — provide exercise instructions, record sets/reps or duration, and manage rest periods.
4. **Preserve the work** — persist session and set-level records locally and support recovery of an in-progress session.
5. **Explain the next step** — evaluate recorded performance with deterministic progression rules and present a reasoned outcome.

## Engineering contributions demonstrated

| Area | Engineering work in the repository |
|---|---|
| Flutter application structure | Feature-first modules with presentation, application, domain, and data responsibilities |
| State management | Riverpod providers and state controllers |
| Navigation | Centralized GoRouter configuration |
| Persistence | SQLite-backed local records for workout sessions and related data |
| Backend integration | Supabase exercise-catalog retrieval and local caching |
| Media | Remote exercise-video playback with image fallback |
| Domain logic | Deterministic progression decisions with safety-related guards |
| Reliability | In-progress workout recovery and selected persistence/error-handling tests |
| Quality workflow | GitHub Actions analysis and automated test jobs |
| Localization | Indonesian and English localization infrastructure |

## Architecture

The intended dependency flow is:

```text
Flutter UI
   ↓
Riverpod controllers
   ↓
Application orchestration
   ↓
Domain rules and repository contracts
   ↓
Repository implementations
   ↓
SQLite / Supabase
```

The project is deliberately pragmatic. Some legacy screens still access concrete repositories or the database singleton, and the database layer still needs formal versioned migrations. Those are documented improvement areas, not capabilities to conceal.

## Technical decisions worth discussing with a client

### Local-first workout execution

Workout sessions are persisted locally so the core act of recording a workout is not designed around a permanent network connection. The remote exercise catalog is cached locally when data is available.

**Current boundary:** first-install behavior with an empty catalog and no network still needs a complete, tested recovery experience. Do not describe the entire application as fully offline-capable.

### Explainable progression

Progression decisions are implemented as deterministic domain logic. The engine can produce progress, maintain, regress, recover, or reassess outcomes based on recorded performance and safety-related inputs.

**Why it matters:** business rules can be unit-tested independently from Flutter widgets and can provide a user-readable reason rather than an opaque recommendation.

### Data ownership and consent

SQLite is the local baseline for personal workout data. Personal cloud synchronization is guarded by account eligibility and explicit consent.

**Current boundary:** a complete end-to-end authentication and synchronization journey, including durable retry/outbox behavior, is not yet verified.

## Current scope and limitations

The following statements are intentionally conservative:

- Android is the primary development and CI/distribution target.
- iOS, Web, and desktop production readiness has not been established.
- Some progress and analytics paths still need sample/fallback data removed and calculations validated against real persisted records.
- SQLite schema upgrades exist through version 3, but migration hardening remains: a compatibility helper suppresses errors and one schema check runs outside the versioned upgrade flow.
- Some architecture boundaries are not yet consistently enforced in legacy areas.
- Exercise-media attribution and usage rights must be reviewed before public product distribution.

For the detailed inventory, see [Product Scope & Delivery Status](PRODUCT_SCOPE_AND_STATUS.md).

## Demo checklist

Before sending this project to a prospective client, capture real screenshots or a short screen recording from a running build:

- [ ] Onboarding and plan preview.
- [ ] Home screen and current program.
- [ ] Exercise detail and instructions.
- [ ] Active workout with set entry.
- [ ] Rest timer.
- [ ] Workout completion and progression explanation.
- [ ] Progress screen with clearly identified real or demo data.

Do not use mockup screenshots as proof of implemented functionality. If demo data is used, label it as demo data.

## What this project demonstrates to a client

- Ability to build a multi-feature Flutter application rather than a single isolated screen.
- Experience integrating mobile UI with local persistence and a remote backend.
- Ability to separate deterministic business rules from presentation code.
- Awareness of reliability, privacy, testing, and platform limitations.
- Willingness to document technical debt and prioritize product correctness.

## Contact

**Adi Munawar**  
Flutter / Mobile App Developer  
[GitHub](https://github.com/adimunawar) · [LinkedIn](https://www.linkedin.com/in/adi-munawar/)
