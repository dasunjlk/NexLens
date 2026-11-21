# Sprint SP01: Walking Skeleton

| | |
|---|---|
| **Document** | Sprint SP01 — Walking Skeleton |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp01.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp01.svg](../../diagrams/sp01.svg).

**Goal:** UI demo running on mock data from the first day of the sprint, frozen contracts, backend base and dataset work started. The UI is wired to the backend in later sprints.

> UI screen list, design resources and UI documentation will be added to this section later.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T009 | Router contract v1 | Final router output contract (ranked domains, confidence, unresolved) | A | `Task/T009-router-contract` | T006, T016 (SS) |
| T010 | Labelling setup | Label schema and labelling tool setup | A | `Task/T010-labelling-setup` | None |
| T011 | Evaluation harness | Script for accuracy, per-domain confusion matrix, latency | A | `Task/T011-eval-harness` | T010 |
| T012 | Dataset batch 1 | Collect and label first 50 images | A | `Task/T012-dataset-batch1` | T010 |
| T013 | Barcode decoding | Barcode scan, checksum validation | B | `Task/T013-barcode-decode` | T007 |
| T014 | Product API clients | Open Food Facts and Open Library clients with recorded fixtures | B | `Task/T014-product-clients` | T004 |
| T015 | Local database | Encrypted local schema for history and product cache | B | `Task/T015-local-db` | T007 |
| T016 | Pipeline interface | Common pipeline interface and registry (client and API) | C | `Task/T016-pipeline-interface` | T006, T009 (SS) |
| T017 | Supabase setup | Auth, tables, row-level security, storage buckets | C | `Task/T017-supabase-setup` | T005 |
| T018 | API proxy | Proxy skeleton, secrets config, Gemini client | C | `Task/T018-api-proxy` | T005, T016 |
| T019 | Text OCR | On-device OCR baseline for the text lane | C | `Task/T019-text-ocr` | T016, T018 |
| T020 | Design system | Theme, typography, reusable components | D | `Task/T020-design-system` | T007 |
| T021 | Capture | Camera capture, orientation correction, compression | D | `Task/T021-capture-screen` | T020 |
| T022 | Result layouts and auth | Mock result layouts for five domains; login and register screens | D | `Task/T022-result-auth-ui` | T020 |
| T023 | Chat shell | Conversation interface shell with mock responses | D | `Task/T023-chat-shell` | T020, T022 |

**Task dependencies (SP01)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP01 task dependency diagram](../diagrams/sp01.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
