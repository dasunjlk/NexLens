---
title: Sprint SP01 — Walking Skeleton
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/01.svg]
---

# Sprint SP01: Walking Skeleton

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/01.svg](../../diagrams/01.svg).

**Goal:** UI demo running on mock data from the first day of the sprint, frozen contracts, backend base and dataset work started. The UI is wired to the backend in later sprints.

> UI screen list, design resources and UI documentation will be added to this section later.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T007 | Router contract v1 | Final router output contract (ranked domains, confidence, unresolved) | A | `Task/T007-router-contract` | T005, T014 (SS) |
| T008 | Labelling setup | Label schema and labelling tool setup | A | `Task/T008-labelling-setup` | None |
| T009 | Evaluation harness | Script for accuracy, per-domain confusion matrix, latency | A | `Task/T009-eval-harness` | T008 |
| T010 | Dataset batch 1 | Collect and label first 50 images | A | `Task/T010-dataset-batch1` | T008 |
| T011 | Barcode decoding | Barcode scan, checksum validation | B | `Task/T011-barcode-decode` | T006 |
| T012 | Product API clients | Open Food Facts and Open Library clients with recorded fixtures | B | `Task/T012-product-clients` | T003 |
| T013 | Local database | Encrypted local schema for history and product cache | B | `Task/T013-local-db` | T006 |
| T014 | Pipeline interface | Common pipeline interface and registry (client and API) | C | `Task/T014-pipeline-interface` | T005, T007 (SS) |
| T015 | Supabase setup | Auth, tables, row-level security, storage buckets | C | `Task/T015-supabase-setup` | T004 |
| T016 | API proxy | Proxy skeleton, secrets config, Gemini client | C | `Task/T016-api-proxy` | T004, T014 |
| T017 | Text OCR | On-device OCR baseline for the text lane | C | `Task/T017-text-ocr` | T014, T016 |
| T018 | Design system | Theme, typography, reusable components | D | `Task/T018-design-system` | T006 |
| T019 | Capture | Camera capture, orientation correction, compression | D | `Task/T019-capture-screen` | T018 |
| T020 | Result layouts and auth | Mock result layouts for five domains; login and register screens | D | `Task/T020-result-auth-ui` | T018 |
| T021 | Chat shell | Conversation interface shell with mock responses | D | `Task/T021-chat-shell` | T018, T020 |

**Task dependencies (SP01)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP01 task dependency diagram](../diagrams/sp01.svg)


**Task dependencies (SP01)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP01 task dependency diagram](../diagrams/01.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
