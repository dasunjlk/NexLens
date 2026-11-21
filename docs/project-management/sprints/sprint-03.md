# Sprint SP03: All Five Domains and Grounded Chat

| | |
|---|---|
| **Document** | Sprint SP03 — All Five Domains and Grounded Chat |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp03.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp03.svg](../../diagrams/sp03.svg).

**Goal:** All five domains live, grounded conversation v1, router baseline measured. Plan for about 70% capacity.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T038 | Router baseline run 1 | Run both strategies on the evaluation set, record results | A | `Task/T038-router-eval-run1` | T024, T025, T026, T027, T011 |
| T039 | Training data prep | Dataset preparation and augmentation pipeline | A | `Task/T039-training-data-prep` | T027, T046 |
| T040 | Classifier v0 | First fine-tuned domain classifier (runs on external GPU) | A | `Task/T040-classifier-v0` | T027, T039 (SS) |
| T041 | Local vector store | On-device vector store and history embeddings | B | `Task/T041-semantic-store` | T015, T037 |
| T042 | Offer enrichment | Implement offer enrichment for products | B | `Task/T042-offer-enrichment` | T030 |
| T043 | Product tests | Fixtures and tests meeting the coverage gate | B | `Task/T043-product-tests` | T028, T029 |
| T044 | Food pipeline | Probable dish, likely ingredients, representative recipe | C | `Task/T044-food-pipeline` | T016, T033 |
| T045 | Flora and fauna pipeline | Species candidates with confidence, care or habitat notes | C | `Task/T045-flora-fauna-pipeline` | T016, T033 |
| T046 | Consent and training upload | Consent flow and storage of opted-in images | C | `Task/T046-training-upload` | T017 |
| T047 | Cost and latency logging | Per-request cost and latency logging | C | `Task/T047-cost-tracking` | T033 |
| T048 | Conversation layer v1 | Grounded follow-up answers, uncertainty statements | D | `Task/T048-conversation-layer` | T034, T044, T045 |
| T049 | Chat wiring | Connect chat to result context, implement persistence boundary | D | `Task/T049-chat-wiring` | T048, T023, T036, T037 |
| T050 | Food and flora screens | Connect food and flora/fauna result screens to live data | D | `Task/T050-food-flora-ui` | T044, T045, T035 |

**Task dependencies (SP03)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP03 task dependency diagram](../diagrams/sp03.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
