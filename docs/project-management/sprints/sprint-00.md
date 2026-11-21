# Sprint SP00: Setup

| | |
|---|---|
| **Document** | Sprint SP00 — Setup |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp00.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp00.svg](../../diagrams/sp00.svg).

**Goal:** Repository, CI, API smoke tests, draft contracts and the app scaffold are ready.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T001 | Repository setup | Create repo, branch protection, PR template, CODEOWNERS | A | `Task/T001-repo-setup` | None |
| T002 | CI pipeline | GitHub Actions for lint, test and coverage gate | A | `Task/T002-ci-pipeline` | T001 |
| T004 | Product API check | Smoke-test scripts for Open Food Facts and Open Library (reachability, limits) | B | `Task/T004-product-api-check` | None |
| T005 | Platform API check | Smoke-test scripts for Pl@ntNet, Gemini, Supabase and hosting | C | `Task/T005-platform-api-check` | None |
| T006 | Contract draft v0 | Draft unified result schema and pipeline interface | C | `Task/T006-contract-draft` | None |
| T007 | Flutter scaffold | Project skeleton, folder structure, lint rules | D | `Task/T007-flutter-scaffold` | T001 |

**Task dependencies (SP00)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP00 task dependency diagram](../diagrams/sp00.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
