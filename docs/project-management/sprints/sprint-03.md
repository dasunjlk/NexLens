---
title: Sprint SP03 — All Five Domains and Grounded Chat
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/03.svg]
---

# Sprint SP03: All Five Domains and Grounded Chat

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/03.svg](../../diagrams/03.svg).

**Goal:** All five domains live, grounded conversation v1, router baseline measured. Plan for about 70% capacity.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T036 | Router baseline run 1 | Run both strategies on the evaluation set, record results | A | `Task/T036-router-eval-run1` | T022, T023, T024, T025, T009 |
| T037 | Training data prep | Dataset preparation and augmentation pipeline | A | `Task/T037-training-data-prep` | T025, T044 |
| T038 | Classifier v0 | First fine-tuned domain classifier (runs on external GPU) | A | `Task/T038-classifier-v0` | T025, T037 (SS) |
| T039 | Local vector store | On-device vector store and history embeddings | B | `Task/T039-semantic-store` | T013, T035 |
| T040 | Offer enrichment | Implement offer enrichment for products | B | `Task/T040-offer-enrichment` | T028 |
| T041 | Product tests | Fixtures and tests meeting the coverage gate | B | `Task/T041-product-tests` | T026, T027 |
| T042 | Food pipeline | Probable dish, likely ingredients, representative recipe | C | `Task/T042-food-pipeline` | T014, T031 |
| T043 | Flora and fauna pipeline | Species candidates with confidence, care or habitat notes | C | `Task/T043-flora-fauna-pipeline` | T014, T031 |
| T044 | Consent and training upload | Consent flow and storage of opted-in images | C | `Task/T044-training-upload` | T015 |
| T045 | Cost and latency logging | Per-request cost and latency logging | C | `Task/T045-cost-tracking` | T031 |
| T046 | Conversation layer v1 | Grounded follow-up answers, uncertainty statements | D | `Task/T046-conversation-layer` | T032, T042, T043 |
| T047 | Chat wiring | Connect chat to result context, implement persistence boundary | D | `Task/T047-chat-wiring` | T046, T021, T034, T035 |
| T048 | Food and flora screens | Connect food and flora/fauna result screens to live data | D | `Task/T048-food-flora-ui` | T042, T043, T033 |

**Task dependencies (SP03)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP03 task dependency diagram](../diagrams/sp03.svg)


**Task dependencies (SP03)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP03 task dependency diagram](../diagrams/03.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
