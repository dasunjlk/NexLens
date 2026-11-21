# Sprint SP04: Extended Features I

| | |
|---|---|
| **Document** | Sprint SP04 — Extended Features I |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp04.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp04.svg](../../diagrams/sp04.svg).

**Goal:** On-device model, cascade design, multilingual text, scanning, comparison, search, speech and export.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T052 | Quantized classifier | INT8 conversion and device benchmark | A | `Task/T052-quantized-classifier` | T040 |
| T053 | Fine-tune v1 | Retrain on the full dataset | A | `Task/T053-finetune-v1` | T039, T040, T046 |
| T054 | Model cascade v1 | Edge model first, cloud model on low confidence | A | `Task/T054-model-cascade` | T052, T025, T047 |
| T055 | Final evaluation dataset | Complete 200-image set with second annotator | A | `Task/T055-dataset-final` | T027 |
| T056 | Unknown-barcode fallback | Identify products from packaging text when barcode is unknown | B | `Task/T056-unknown-barcode-fallback` | T028, T019 |
| T057 | Product comparison | Compare multiple products side by side (logic) | B | `Task/T057-product-comparison` | T042, T028 |
| T058 | Semantic search | Natural-language search over history | B | `Task/T058-semantic-search` | T041 |
| T059 | Multilingual text | Language detection, non-English OCR, translation | C | `Task/T059-multilingual-text` | T031 |
| T060 | Document scanning | Perspective-corrected document capture | C | `Task/T060-document-scanning` | T031, T021 |
| T061 | Proxy deployment | Hosted proxy, environments, rate limits | C | `Task/T061-proxy-deployment` | T033, T047 |
| T062 | Text-to-speech | Read results aloud with language voices | D | `Task/T062-tts` | T050, T059 (SS) |
| T063 | Result export | Export results as JSON and PDF | D | `Task/T063-result-export` | T050, T037 |
| T064 | Comparison and search UI | Interface for comparison and history search | D | `Task/T064-comparison-search-ui` | T057, T058 |
| T065 | Usability round 1 | Run usability tests and fix findings | D | `Task/T065-usability-fixes` | T049, T050 |

**Task dependencies (SP04)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP04 task dependency diagram](../diagrams/sp04.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
