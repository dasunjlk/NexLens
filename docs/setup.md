# Setup Guide

Values marked TBD are filled in as the corresponding tasks land (T002 CI, T006 Flutter scaffold,
T016 proxy). This file is what [../AGENTS.md](../AGENTS.md) §Commands points at.

## Prerequisites

| Tool | Purpose | Version |
|---|---|---|
| Flutter SDK (Dart) | Mobile client [HLD §5.2] | Flutter 3.47.x (Dart >=3.13.0) [T006] |
| Android SDK / platform tools | Build + devices [SRS §2.4.2] | TBD |
| Python | FastAPI proxy & ML tooling [HLD §5.5] | Python 3.12 (CI) [ci.yml] |
| Git + GitHub account | Version control [HLD §5.7] | — |
| Test device(s) | Real-device testing incl. one lower-spec handset [Brief §7 gate 6] | TBD (OI-08) |

## Environments

dev / test / prod are fully separate, each with its own keys; the app selects the environment via
Flutter build flavors, not code changes; real user data never enters dev or test [HLD §8.1]. The
proxy runs locally in dev, staging in test, production on Cloud Run [HLD §8.1, §8.3].

## Configuration and secrets

No secrets in the repository; use environment variables and `.env.example` [project-structure §3;
AGENTS.md]. Third-party keys exist only on the proxy as Cloud Run secrets [HLD §7.6]. API keys,
endpoints, model versions and thresholds are stored separately from application code [SRS §2.4.3;
FR-77].

The Flutter text summarization and explanation services call the authenticated backend proxy at
`/v1/gemini/generate`; configure its origin with
`--dart-define=BACKEND_BASE_URL=https://<proxy-host>`. The app uses the current Supabase access
token for proxy authentication. Gemini credentials remain on the backend [HLD §7.6; T016, T029].

## Commands

Effective once T006 (scaffold) and T002 (CI) land [Sprint Plan §3; HLD §8.4]:

| Purpose | Command |
|---|---|
| Format | `dart format .` [HLD §8.4] |
| Static analysis | `flutter analyze --no-fatal-infos` [HLD §8.4] |
| Unit/widget tests | `flutter test` [HLD §5.7] |
| Integration tests | `flutter test integration_test` [HLD §5.7] |
| Backend tests | `pytest` [HLD §5.7] |
| ML tests & lint | `cd ml && ruff check . && black --check . && mypy labelling evaluation tests && pytest` [T008/T009] |
| Run app (debug) | `cd app && flutter run` [HLD §8.1] |
| Build release APK | `cd app && flutter build apk --release` [HLD §8.2] |
| Run proxy locally | `cd backend && uvicorn app.main:app --reload` [T016; HLD §8.1] |

CI additionally runs the coverage gate and I1–I7 contract tests with recorded fixtures on every PR
[HLD §8.4].

## Models

Quantized model files are bundled as app assets (assumption); if the APK becomes too large they
move to a verified first-run download with checksum verification [HLD §8.2]; the size-budget
decision is OI-10. Model versions are recorded per release [HLD §8.2; NFR-63].

## First-run checklist (developer)

1. Clone, create a branch per [git-workflow.md](git-workflow.md) §1 (`Task/T<id>-<name>`).
2. Copy `.env.example` to `.env` and fill non-secret local settings (secret values live in proxy
   config, not here) [project-structure §3; HLD §7.6].
3. Run the format/analyze/test commands above before opening a PR [AGENTS.md].

## Open Questions

- Tool version pins (Android SDK) — owner: DevOps Lead (Flutter pinned in T006; Python 3.12 pinned in CI).
- Exact flavor configuration — owner: Mobile Dev Lead / Backend Lead (T016/T058).
