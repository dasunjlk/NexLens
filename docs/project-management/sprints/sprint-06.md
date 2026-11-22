---
title: Sprint SP06 — Integration and Evaluation
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/06.svg]
---

# Sprint SP06: Integration and Evaluation

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/06.svg](../../diagrams/06.svg).

**Goal:** Final evaluation, all features merged, release candidate. **Feature freeze on 15 Feb.** Merge everything to `develop` by 13 Feb.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T076 | Final evaluation run | 200-image run: confusion matrices, cost, latency | A | `Task/T076-final-evaluation` | T065, T052 |
| T077 | Model finalisation | Final model selection and versioning | A | `Task/T077-model-finalisation` | T050, T064 |
| T078 | Release candidate | RC1 build and regression suite | A | `Task/T078-release-candidate` | T077, T083, T086 |
| T079 | Product end-to-end tests | Product lane tests with failure injection | B | `Task/T079-product-e2e-tests` | T067 |
| T080 | Product polish | Comparison and offer refinements | B | `Task/T080-product-polish` | T054, T061 |
| T081 | Low-spec performance | Memory and speed tuning on the low-spec device | B | `Task/T081-lowspec-performance` | T067, T068, T069 |
| T082 | API resilience | Timeouts, retries, circuit breaker | C | `Task/T082-api-resilience` | T058, T069 |
| T083 | Pipeline integration tests | Five domains plus multi-lane tests | C | `Task/T083-pipeline-integration-tests` | T063, T069, T070 |
| T084 | Usability round 2 | Second round of tests and fixes | D | `Task/T084-usability-round2` | T075, T062 |
| T085 | Final UI pass | Consistency and polish | D | `Task/T085-ui-final` | T072, T073 |
| T086 | Test coverage | Complete widget and integration tests, coverage at least 80% | D | `Task/T086-test-coverage` | T079, T083 |

**Task dependencies (SP06)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP06 task dependency diagram](../diagrams/sp06.svg)


**Task dependencies (SP06)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP06 task dependency diagram](../diagrams/06.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
