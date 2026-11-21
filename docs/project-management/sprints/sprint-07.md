# Sprint SP07: Hardening and Release

| | |
|---|---|
| **Document** | Sprint SP07 — Hardening and Release |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp07.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp07.svg](../../diagrams/sp07.svg).

**Goal:** Bug fixes only, no new features. Release v1.0 and finalise the repository.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T093 | Release blockers | Triage and fix release-blocking bugs | A | `Task/T093-release-blockers` | T082 |
| T094 | Release v1.0 | Signed APK, GitHub Release, tag | A | `Task/T094-release-v1` | T093, T097, T100, T101, T103 |
| T096 | Repository final | README, setup and deployment guide, repo cleanup | A | `Task/T096-repo-final` | T093, T101 |
| T097 | Product lane fixes | Bug fixes in product and data lane | B | `Task/T097-product-fixes` | T082 |
| T099 | Demo data | Fixtures and sample data for demos | B | `Task/T099-demo-data` | T097 |
| T100 | Platform fixes | Bug fixes in platform and pipelines | C | `Task/T100-platform-fixes` | T082 |
| T101 | Deployment verification | Redeploy from scratch, backup and restore test | C | `Task/T101-deployment-verification` | T086 |
| T103 | UI fixes | Bug fixes in the application | D | `Task/T103-ui-fixes` | T082 |
| T104 | In-app help | Onboarding and in-app help text | D | `Task/T104-in-app-help` | T090 |

**Task dependencies (SP07)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP07 task dependency diagram](../diagrams/sp07.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
