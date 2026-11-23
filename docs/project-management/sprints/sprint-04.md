---
title: Sprint SP04 — Extended Features I
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/04.svg]
---

# Sprint SP04: Extended Features I

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/04.svg](../../diagrams/04.svg).

**Goal:** On-device model, cascade design, multilingual text, scanning, comparison, search, speech and export.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T049 | Quantized classifier | INT8 conversion and device benchmark | A | `Task/T049-quantized-classifier` | T038 |
| T050 | Fine-tune v1 | Retrain on the full dataset | A | `Task/T050-finetune-v1` | T037, T038, T044 |
| T051 | Model cascade v1 | Edge model first, cloud model on low confidence | A | `Task/T051-model-cascade` | T049, T023, T045 |
| T052 | Final evaluation dataset | Complete 200-image set with second annotator | A | `Task/T052-dataset-final` | T025 |
| T053 | Unknown-barcode fallback | Identify products from packaging text when barcode is unknown | B | `Task/T053-unknown-barcode-fallback` | T026, T017 |
| T054 | Product comparison | Compare multiple products side by side (logic) | B | `Task/T054-product-comparison` | T040, T026 |
| T055 | Semantic search | Natural-language search over history | B | `Task/T055-semantic-search` | T039 |
| T056 | Multilingual text | Language detection, non-English OCR, translation | C | `Task/T056-multilingual-text` | T029 |
| T057 | Document scanning | Perspective-corrected document capture | C | `Task/T057-document-scanning` | T029, T019 |
| T058 | Proxy deployment | Hosted proxy, environments, rate limits | C | `Task/T058-proxy-deployment` | T031, T045 |
| T059 | Text-to-speech | Read results aloud with language voices | D | `Task/T059-tts` | T048, T056 (SS) |
| T060 | Result export | Export results as JSON and PDF | D | `Task/T060-result-export` | T048, T035 |
| T061 | Comparison and search UI | Interface for comparison and history search | D | `Task/T061-comparison-search-ui` | T054, T055 |
| T062 | Usability round 1 | Run usability tests and fix findings | D | `Task/T062-usability-fixes` | T047, T048 |

**Task dependencies (SP04)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP04 task dependency diagram](../diagrams/sp04.svg)


**Task dependencies (SP04)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP04 task dependency diagram](../diagrams/04.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
