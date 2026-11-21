# Sprint SP02: Router v1 and First Lanes

| | |
|---|---|
| **Document** | Sprint SP02 — Router v1 and First Lanes |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp02.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp02.svg](../../diagrams/sp02.svg).

**Goal:** Router v1 with an uncertainty path; text, equation and product lanes working end to end, with the UI wired to live data.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T024 | Deterministic pre-filter | Barcode and text detection pre-filter strategy | A | `Task/T024-router-prefilter` | T009, T013, T019 |
| T025 | VLM classifier strategy | Vision-model domain classifier with structured output and confidence | A | `Task/T025-router-vlm` | T009, T018 |
| T026 | Uncertainty policy | Confidence threshold and ask-user fallback rules | A | `Task/T026-uncertainty-policy` | T024, T025, T011 |
| T027 | Dataset batch 2 | Extend to 100 labelled images, second annotator | A | `Task/T027-dataset-batch2` | T012 |
| T028 | Product pipeline | Product and publication results on the common interface | B | `Task/T028-product-pipeline` | T013, T014, T016 |
| T029 | Product cache and offline | Caching, offline behaviour, rate-limit and failure handling | B | `Task/T029-product-cache` | T028, T015 |
| T030 | Offer prototype | Select and prototype offer-enrichment source | B | `Task/T030-offer-prototype` | T028 |
| T031 | Text pipeline | Transcription, summary and explanation | C | `Task/T031-text-pipeline` | T016, T019 |
| T032 | Equation pipeline | Expression parsing, symbolic solver, step-by-step explanation | C | `Task/T032-equation-pipeline` | T016, T018 |
| T033 | Recognize endpoint | Single endpoint wiring router and registered pipelines | C | `Task/T033-recognize-endpoint` | T031, T032, T025 |
| T034 | Recognition flow | Wire capture, router, pipeline and result in the app | D | `Task/T034-recognition-flow` | T033, T021 |
| T035 | Live result screens | Connect text, equation and product result screens to live data | D | `Task/T035-live-result-ui` | T034, T028, T031, T032, T022 |
| T036 | Uncertainty UI | Domain chooser prompt when router is unresolved | D | `Task/T036-uncertainty-ui` | T034, T026 (SS) |
| T037 | History screen | History list and detail from the local database | D | `Task/T037-history-screen` | T034, T015 |

**Task dependencies (SP02)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP02 task dependency diagram](../diagrams/sp02.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
