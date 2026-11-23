---
title: Sprint SP07 — Hardening and Release
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/07.svg]
---

# Sprint SP07: Hardening and Release

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/07.svg](../../diagrams/07.svg).

**Goal:** Bug fixes only, no new features. Release v1.0 and finalise the repository.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T087 | Release blockers | Triage and fix release-blocking bugs | A | `Task/T087-release-blockers` | T078 |
| T088 | Release v1.0 | Signed APK, GitHub Release, tag | A | `Task/T088-release-v1` | T087, T090, T092, T093, T094 |
| T089 | Repository final | README, setup and deployment guide, repo cleanup | A | `Task/T089-repo-final` | T087, T093 |
| T090 | Product lane fixes | Bug fixes in product and data lane | B | `Task/T090-product-fixes` | T078 |
| T091 | Demo data | Fixtures and sample data for demos | B | `Task/T091-demo-data` | T090 |
| T092 | Platform fixes | Bug fixes in platform and pipelines | C | `Task/T092-platform-fixes` | T078 |
| T093 | Deployment verification | Redeploy from scratch, backup and restore test | C | `Task/T093-deployment-verification` | T082 |
| T094 | UI fixes | Bug fixes in the application | D | `Task/T094-ui-fixes` | T078 |
| T095 | In-app help | Onboarding and in-app help text | D | `Task/T095-in-app-help` | T085 |

**Task dependencies (SP07)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP07 task dependency diagram](../diagrams/sp07.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
