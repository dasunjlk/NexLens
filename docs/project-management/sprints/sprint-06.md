# Sprint SP06: Integration and Evaluation

| | |
|---|---|
| **Document** | Sprint SP06 — Integration and Evaluation |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp06.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp06.svg](../../diagrams/sp06.svg).

**Goal:** Final evaluation, all features merged, release candidate. **Feature freeze on 12 Feb.** Merge everything to `develop` by 10 Feb.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T079 | Final evaluation run | 200-image run: confusion matrices, cost, latency | A | `Task/T079-final-evaluation` | T068, T055 |
| T081 | Model finalisation | Final model selection and versioning | A | `Task/T081-model-finalisation` | T053, T067 |
| T082 | Release candidate | RC1 build and regression suite | A | `Task/T082-release-candidate` | T081, T088, T091 |
| T083 | Product end-to-end tests | Product lane tests with failure injection | B | `Task/T083-product-e2e-tests` | T070 |
| T084 | Product polish | Comparison and offer refinements | B | `Task/T084-product-polish` | T057, T064 |
| T085 | Low-spec performance | Memory and speed tuning on the low-spec device | B | `Task/T085-lowspec-performance` | T070, T071, T072 |
| T086 | API resilience | Timeouts, retries, circuit breaker | C | `Task/T086-api-resilience` | T061, T072 |
| T088 | Pipeline integration tests | Five domains plus multi-lane tests | C | `Task/T088-pipeline-integration-tests` | T066, T072, T073 |
| T089 | Usability round 2 | Second round of tests and fixes | D | `Task/T089-usability-round2` | T078, T065 |
| T090 | Final UI pass | Consistency and polish | D | `Task/T090-ui-final` | T075, T076 |
| T091 | Test coverage | Complete widget and integration tests, coverage at least 80% | D | `Task/T091-test-coverage` | T083, T088 |

**Task dependencies (SP06)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP06 task dependency diagram](../diagrams/sp06.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
