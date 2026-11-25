---
title: Sprint SP02 — Router v1 and First Lanes
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/02.svg]
---

# Sprint SP02: Router v1 and First Lanes

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/02.svg](../../diagrams/02.svg).

**Goal:** Router v1 with an uncertainty path; text, equation and product lanes working end to end, with the UI wired to live data.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T022 | Deterministic pre-filter | Barcode and text detection pre-filter strategy | A | `Task/T022-router-prefilter` | T007, T011, T017 |
| T023 | VLM classifier strategy | Vision-model domain classifier with structured output and confidence | A | `Task/T023-router-vlm` | T007, T016 |
| T024 | Uncertainty policy | Confidence threshold and ask-user fallback rules | A | `Task/T024-uncertainty-policy` | T022, T023, T009 |
| T025 | Dataset batch 2 | Extend to 100 labelled images, second annotator | A | `Task/T025-dataset-batch2` | T010 |
| T026 | Product pipeline | Product and publication results on the common interface | B | `Task/T026-product-pipeline` | T011, T012, T014 |
| T027 | Product cache and offline | Caching, offline behaviour, rate-limit and failure handling | B | `Task/T027-product-cache` | T026, T013 |
| T028 | Offer prototype | Select and prototype offer-enrichment source | B | `Task/T028-offer-prototype` | T026 |
| T029 | Text pipeline | Transcription, summary and explanation | C | `Task/T029-text-pipeline` | T014, T017 |
| T030 | Equation pipeline | Expression parsing, symbolic solver, step-by-step explanation | C | `Task/T030-equation-pipeline` | T014, T016 |
| T031 | Recognize endpoint | Single endpoint wiring router and registered pipelines | C | `Task/T031-recognize-endpoint` | T029, T030, T023 |
| T032 | Recognition flow | Wire capture, router, pipeline and result in the app | D | `Task/T032-recognition-flow` | T031, T019 |
| T033 | Live result screens | Connect text, equation and product result screens to live data | D | `Task/T033-live-result-ui` | T032, T026, T029, T030, T020 |
| T034 | Uncertainty UI | Domain chooser prompt when router is unresolved | D | `Task/T034-uncertainty-ui` | T032, T024 (SS) |
| T035 | History screen | History list and detail from the local database | D | `Task/T035-history-screen` | T032, T013 |

**Task dependencies (SP02)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP02 task dependency diagram](../diagrams/sp02.svg)


**Task dependencies (SP02)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP02 task dependency diagram](../diagrams/02.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
