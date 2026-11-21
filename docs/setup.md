# Setup Guide

| | |
|---|---|
| **Document** | Setup Guide |
| **Owner** | DevOps Lead |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | README.md, ../AGENTS.md, operations/README.md |


Values marked TBD are filled in as the corresponding tasks land (T002 CI, T007 Flutter scaffold,
T018 proxy). This file is what [../AGENTS.md](../AGENTS.md) §Commands points at.

## Prerequisites

| Tool | Purpose | Version |
|---|---|---|
| Flutter SDK (Dart) | Mobile client [HLD §5.2] | TBD (owner: DevOps Lead) |
| Android SDK / platform tools | Build + devices [SRS §2.4.2] | TBD |
| Python | FastAPI proxy [HLD §5.5] | TBD |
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

## Commands

Effective once T007 (scaffold) and T002 (CI) land [Sprint Plan §3; HLD §8.4]:

| Purpose | Command |
|---|---|
| Format | `dart format .` [HLD §8.4] |
| Static analysis | `flutter analyze` [HLD §8.4] |
| Unit/widget tests | `flutter test` [HLD §5.7] |
| Integration tests | `flutter test integration_test` [HLD §5.7] |
| Backend tests | `pytest` [HLD §5.7] |
| Run app (debug, dev flavor) | TBD (owner: Mobile Dev Lead) |
| Build release APK | TBD (owner: Mobile Dev Lead) — signed release per [HLD §8.2] |
| Run proxy locally | TBD (owner: Backend Lead) — FastAPI in `backend/` [HLD §8.1] |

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

- Tool version pins (Flutter, Python, Android SDK) — owner: DevOps Lead.
- Exact flavor/run/build invocations — owner: Mobile Dev Lead / Backend Lead (T007/T018).
