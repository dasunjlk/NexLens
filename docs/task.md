# NexLens: Task Plan

Project completion target: 28 February 2027. Sprints are 14 days (weekends included).

**Interactive view:** open [task.html](task.html) in a browser — it renders this board as a
visual task map with dependency chains, search and status filters (serve `docs/` over a local
web server, e.g. `python -m http.server`, to read the live board; opened directly via file://
it shows its embedded snapshot).

Statuses below are the snapshot of 2026-11-21. Sprint goals, full task descriptions and
per-sprint dependency diagrams: [NexLens_Sprint_Plan.md](project-management/NexLens_Sprint_Plan.md)
(plan of record) and [diagrams/](diagrams/).

## Conventions

- **ID:** Permanent task ID (`T001`, `T002`, ...). IDs are never reused, so the numbering may skip. Dependencies refer to these IDs.
- **Sprint:** The sprint the task is planned in (see the sprint reference below).
- **Status:**
  - `Blocked`: dependency tasks are not completed, or the task is not in the current sprint yet.
  - `Ready`: all dependency tasks are completed and the task is in the current sprint.
  - `In Progress`: actively being worked on. A member may hold several ready tasks but executes one at a time.
  - `Review`: committed and pushed, waiting for review.
  - `Done`: all reviews finished and merged.
- **Owner:** Members — Dasun (A), Pawani (B), Varminsiva (C), Isira (D).
- **Days:** Estimated working days.
- **Dependencies:** Tasks that must be done first. `(SS)` means the tasks start together and agree a shared contract.
- **Branch:** One task, one branch: `Task/T<ID>-<feature-name>`. Each branch is merged into `develop` by pull request with at least 1 reviewer.

## Sprint Reference

| Sprint | Name | Dates |
|---|---|---|
| SP00 | Setup | 19 Nov – 23 Nov 2026 |
| SP01 | Walking Skeleton | 24 Nov – 7 Dec 2026 |
| SP02 | Router v1 and First Lanes | 8 Dec – 21 Dec 2026 |
| SP03 | All Five Domains and Grounded Chat | 22 Dec 2026 – 4 Jan 2027 |
| SP04 | Extended Features I | 5 Jan – 18 Jan 2027 |
| SP05 | Extended Features II | 19 Jan – 1 Feb 2027 |
| SP06 | Integration and Evaluation (feature freeze 15 Feb) | 2 Feb – 15 Feb 2027 |
| SP07 | Hardening and Release | 16 Feb – 28 Feb 2027 |

## Tasks

| ID | Sprint | Task | Status | Owner | Days | Dependencies | Branch | Primary area |
|---|---|---|---|---|---|---|---|---|
| T001 | SP00 | Repository setup and branch protection | Ready | Dasun | 1 | None | `Task/T001-repo-setup` | Repository-wide |
| T002 | SP00 | CI pipeline (lint, test, coverage gate) | Blocked | Dasun | 2 | T001 | `Task/T002-ci-pipeline` | CI and infrastructure |
| T004 | SP00 | Product API smoke tests (Open Food Facts, Open Library) | Ready | Pawani | 1 | None | `Task/T004-product-api-check` | Product data |
| T005 | SP00 | Platform API smoke tests (Pl@ntNet, Gemini, Supabase, hosting) | Ready | Varminsiva | 1 | None | `Task/T005-platform-api-check` | Platform services |
| T006 | SP00 | Result schema and pipeline interface draft | Ready | Varminsiva | 2 | None | `Task/T006-contract-draft` | API contracts |
| T007 | SP00 | Flutter project scaffold | Blocked | Isira | 1 | T001 | `Task/T007-flutter-scaffold` | Mobile app shell |
| T009 | SP01 | Router output contract v1 | Blocked | Dasun | 1 | T006, T016 (SS) | `Task/T009-router-contract` | API contracts |
| T010 | SP01 | Label schema and labelling tool setup | Blocked | Dasun | 2 | None | `Task/T010-labelling-setup` | Dataset and labelling |
| T011 | SP01 | Evaluation harness (accuracy, confusion matrix, latency) | Blocked | Dasun | 3 | T010 | `Task/T011-eval-harness` | Evaluation |
| T012 | SP01 | Dataset batch 1 (first 50 images) | Blocked | Dasun | 3 | T010 | `Task/T012-dataset-batch1` | Dataset and labelling |
| T013 | SP01 | Barcode decoding and checksum validation | Blocked | Pawani | 3 | T007 | `Task/T013-barcode-decode` | Product data |
| T014 | SP01 | Open Food Facts and Open Library clients with fixtures | Blocked | Pawani | 3 | T004 | `Task/T014-product-clients` | Product data |
| T015 | SP01 | Encrypted local database schema | Blocked | Pawani | 3 | T007 | `Task/T015-local-db` | Mobile local data |
| T016 | SP01 | Pipeline interface and registry | Blocked | Varminsiva | 2 | T006, T009 (SS) | `Task/T016-pipeline-interface` | API contracts |
| T017 | SP01 | Supabase setup (auth, tables, RLS, storage) | Blocked | Varminsiva | 2 | T005 | `Task/T017-supabase-setup` | Backend database |
| T018 | SP01 | API proxy skeleton and Gemini client | Blocked | Varminsiva | 3 | T005, T016 | `Task/T018-api-proxy` | Backend API |
| T019 | SP01 | On-device OCR baseline for the text lane | Blocked | Varminsiva | 2 | T016, T018 | `Task/T019-text-ocr` | Text pipeline |
| T020 | SP01 | Design system and Flutter theme | Blocked | Isira | 3 | T007 | `Task/T020-design-system` | Mobile shared UI |
| T021 | SP01 | Camera capture screen | Blocked | Isira | 2 | T020 | `Task/T021-capture-screen` | Mobile capture |
| T022 | SP01 | Result layouts (mock data) and auth screens | Blocked | Isira | 2 | T020 | `Task/T022-result-auth-ui` | Mobile UI |
| T023 | SP01 | Chat shell with mock responses | Blocked | Isira | 2 | T020, T022 | `Task/T023-chat-shell` | Mobile UI |
| T024 | SP02 | Deterministic pre-filter router strategy | Blocked | Dasun | 2 | T009, T013, T019 | `Task/T024-router-prefilter` | Router |
| T025 | SP02 | Vision-model classifier router strategy | Blocked | Dasun | 3 | T009, T018 | `Task/T025-router-vlm` | Router |
| T026 | SP02 | Confidence threshold and ask-user fallback policy | Blocked | Dasun | 2 | T024, T025, T011 | `Task/T026-uncertainty-policy` | Router |
| T027 | SP02 | Dataset batch 2 (100 images, second annotator) | Blocked | Dasun | 2 | T012 | `Task/T027-dataset-batch2` | Dataset and labelling |
| T028 | SP02 | Product and publication pipeline | Blocked | Pawani | 3 | T013, T014, T016 | `Task/T028-product-pipeline` | Product data |
| T029 | SP02 | Product cache, offline and failure handling | Blocked | Pawani | 3 | T028, T015 | `Task/T029-product-cache` | Product data |
| T030 | SP02 | Offer enrichment prototype | Blocked | Pawani | 2 | T028 | `Task/T030-offer-prototype` | Product data |
| T031 | SP02 | Text pipeline (transcribe, summarise, explain) | Blocked | Varminsiva | 3 | T016, T019 | `Task/T031-text-pipeline` | Text pipeline |
| T032 | SP02 | Equation pipeline (parse, solve, explain steps) | Blocked | Varminsiva | 4 | T016, T018 | `Task/T032-equation-pipeline` | Equation pipeline |
| T033 | SP02 | Recognize endpoint (router plus pipelines) | Blocked | Varminsiva | 2 | T031, T032, T025 | `Task/T033-recognize-endpoint` | Backend API |
| T034 | SP02 | Recognition flow in the app | Blocked | Isira | 2 | T033, T021 | `Task/T034-recognition-flow` | Mobile app flow |
| T035 | SP02 | Live text, equation and product result screens | Blocked | Isira | 3 | T034, T028, T031, T032, T022 | `Task/T035-live-result-ui` | Mobile UI |
| T036 | SP02 | Uncertainty UI (domain chooser) | Blocked | Isira | 2 | T034, T026 (SS) | `Task/T036-uncertainty-ui` | Mobile UI |
| T037 | SP02 | History screen | Blocked | Isira | 2 | T034, T015 | `Task/T037-history-screen` | Mobile local data |
| T038 | SP03 | Router baseline evaluation run 1 | Blocked | Dasun | 2 | T024, T025, T026, T027, T011 | `Task/T038-router-eval-run1` | Evaluation |
| T039 | SP03 | Training data preparation and augmentation | Blocked | Dasun | 2 | T027, T046 | `Task/T039-training-data-prep` | AI models |
| T040 | SP03 | Domain classifier v0 | Blocked | Dasun | 3 | T027, T039 (SS) | `Task/T040-classifier-v0` | AI models |
| T041 | SP03 | Local vector store and history embeddings | Blocked | Pawani | 3 | T015, T037 | `Task/T041-semantic-store` | Mobile local data |
| T042 | SP03 | Offer enrichment | Blocked | Pawani | 2 | T030 | `Task/T042-offer-enrichment` | Product data |
| T043 | SP03 | Product fixtures and tests | Blocked | Pawani | 2 | T028, T029 | `Task/T043-product-tests` | Testing |
| T044 | SP03 | Food pipeline | Blocked | Varminsiva | 2 | T016, T033 | `Task/T044-food-pipeline` | Food pipeline |
| T045 | SP03 | Flora and fauna pipeline | Blocked | Varminsiva | 2 | T016, T033 | `Task/T045-flora-fauna-pipeline` | Flora and fauna pipeline |
| T046 | SP03 | Consent flow and training-image upload | Blocked | Varminsiva | 2 | T017 | `Task/T046-training-upload` | Privacy and security |
| T047 | SP03 | Per-request cost and latency logging | Blocked | Varminsiva | 1 | T033 | `Task/T047-cost-tracking` | Backend API |
| T048 | SP03 | Conversation layer v1 (grounded answers) | Blocked | Isira | 3 | T034, T044, T045 | `Task/T048-conversation-layer` | Conversation |
| T049 | SP03 | Chat wiring and persistence boundary | Blocked | Isira | 2 | T048, T023, T036, T037 | `Task/T049-chat-wiring` | Conversation |
| T050 | SP03 | Live food and flora/fauna result screens | Blocked | Isira | 2 | T044, T045, T035 | `Task/T050-food-flora-ui` | Mobile UI |
| T052 | SP04 | INT8 quantized classifier and device benchmark | Blocked | Dasun | 2 | T040 | `Task/T052-quantized-classifier` | AI models |
| T053 | SP04 | Classifier fine-tune v1 | Blocked | Dasun | 2 | T039, T040, T046 | `Task/T053-finetune-v1` | AI models |
| T054 | SP04 | Model cascade v1 (edge first, cloud on low confidence) | Blocked | Dasun | 3 | T052, T025, T047 | `Task/T054-model-cascade` | Router |
| T055 | SP04 | Final evaluation dataset (200 images) | Blocked | Dasun | 2 | T027 | `Task/T055-dataset-final` | Dataset and labelling |
| T056 | SP04 | Unknown-barcode fallback from packaging text | Blocked | Pawani | 3 | T028, T019 | `Task/T056-unknown-barcode-fallback` | Product data |
| T057 | SP04 | Product comparison logic | Blocked | Pawani | 3 | T042, T028 | `Task/T057-product-comparison` | Product data |
| T058 | SP04 | Semantic search over history | Blocked | Pawani | 3 | T041 | `Task/T058-semantic-search` | Mobile local data |
| T059 | SP04 | Multilingual text (language ID, OCR, translation) | Blocked | Varminsiva | 3 | T031 | `Task/T059-multilingual-text` | Text pipeline |
| T060 | SP04 | Perspective-corrected document scanning | Blocked | Varminsiva | 3 | T031, T021 | `Task/T060-document-scanning` | Text pipeline |
| T061 | SP04 | Proxy deployment, environments and rate limits | Blocked | Varminsiva | 2 | T033, T047 | `Task/T061-proxy-deployment` | CI and infrastructure |
| T062 | SP04 | Text-to-speech with language voices | Blocked | Isira | 2 | T050, T059 (SS) | `Task/T062-tts` | Mobile UI |
| T063 | SP04 | Result export (JSON, PDF) | Blocked | Isira | 2 | T050, T037 | `Task/T063-result-export` | Mobile UI |
| T064 | SP04 | Comparison and search UI | Blocked | Isira | 3 | T057, T058 | `Task/T064-comparison-search-ui` | Mobile UI |
| T065 | SP04 | Usability round 1 fixes | Blocked | Isira | 2 | T049, T050 | `Task/T065-usability-fixes` | Mobile UI |
| T066 | SP05 | Multi-label routing | Blocked | Dasun | 3 | T054, T026 | `Task/T066-multi-label-routing` | Router |
| T067 | SP05 | Cascade integration with cost thresholds | Blocked | Dasun | 3 | T054, T052, T061 | `Task/T067-cascade-integration` | Router |
| T068 | SP05 | Router evaluation run 3 (strategies, cost vs accuracy) | Blocked | Dasun | 3 | T066, T067, T055 | `Task/T068-router-eval-run3` | Evaluation |
| T069 | SP05 | Multi-image evidence for products | Blocked | Pawani | 3 | T056, T073 (SS) | `Task/T069-multi-image-evidence` | Product data |
| T070 | SP05 | Offline mode (cache, queue, offline states) | Blocked | Pawani | 3 | T029, T056 | `Task/T070-offline-mode` | Product data |
| T071 | SP05 | History re-query with semantic search | Blocked | Pawani | 2 | T058, T064 | `Task/T071-history-requery` | Mobile local data |
| T072 | SP05 | Continuous video (sampling, stable frames, throttling) | Blocked | Varminsiva | 3 | T052, T061 | `Task/T072-continuous-video` | Video pipeline |
| T073 | SP05 | Multi-image reasoning endpoint | Blocked | Varminsiva | 3 | T033, T048 | `Task/T073-multi-image-backend` | Backend API |
| T074 | SP05 | On-device privacy scrubbing and security review | Blocked | Varminsiva | 3 | T046, T021 | `Task/T074-privacy-scrubbing` | Privacy and security |
| T075 | SP05 | Video mode with freeze frame | Blocked | Isira | 3 | T072 (SS), T021 | `Task/T075-video-mode` | Mobile UI |
| T076 | SP05 | Multi-image capture and multi-label result UI | Blocked | Isira | 2 | T073, T066 | `Task/T076-multi-image-ui` | Mobile UI |
| T077 | SP05 | Conversation over multi-image and multi-label results | Blocked | Isira | 2 | T049, T076 | `Task/T077-conversation-multicontext` | Conversation |
| T078 | SP05 | UX polish (accessibility, error and offline states) | Blocked | Isira | 2 | T065, T070 (SS) | `Task/T078-ux-polish` | Mobile UI |
| T079 | SP06 | Final evaluation run (200 images) | Blocked | Dasun | 3 | T068, T055 | `Task/T079-final-evaluation` | Evaluation |
| T081 | SP06 | Model finalisation and versioning | Blocked | Dasun | 2 | T053, T067 | `Task/T081-model-finalisation` | AI models |
| T082 | SP06 | Release candidate RC1 and regression suite | Blocked | Dasun | 3 | T081, T088, T091 | `Task/T082-release-candidate` | Release |
| T083 | SP06 | Product lane end-to-end tests | Blocked | Pawani | 3 | T070 | `Task/T083-product-e2e-tests` | Testing |
| T084 | SP06 | Product comparison and offer polish | Blocked | Pawani | 2 | T057, T064 | `Task/T084-product-polish` | Product data |
| T085 | SP06 | Low-spec device performance tuning | Blocked | Pawani | 3 | T070, T071, T072 | `Task/T085-lowspec-performance` | Performance |
| T086 | SP06 | API resilience (timeouts, retries, circuit breaker) | Blocked | Varminsiva | 3 | T061, T072 | `Task/T086-api-resilience` | Backend API |
| T088 | SP06 | Pipeline integration tests (five domains, multi-lane) | Blocked | Varminsiva | 4 | T066, T072, T073 | `Task/T088-pipeline-integration-tests` | Testing |
| T089 | SP06 | Usability round 2 fixes | Blocked | Isira | 2 | T078, T065 | `Task/T089-usability-round2` | Mobile UI |
| T090 | SP06 | Final UI consistency pass | Blocked | Isira | 3 | T075, T076 | `Task/T090-ui-final` | Mobile UI |
| T091 | SP06 | Widget and integration tests (coverage at least 80%) | Blocked | Isira | 3 | T083, T088 | `Task/T091-test-coverage` | Testing |
| T093 | SP07 | Release-blocker fixes | Blocked | Dasun | 4 | T082 | `Task/T093-release-blockers` | Release |
| T094 | SP07 | Signed APK, GitHub Release v1.0 and tag | Blocked | Dasun | 2 | T093, T097, T100, T101, T103 | `Task/T094-release-v1` | Release |
| T096 | SP07 | README, setup and deployment guide, repo cleanup | Blocked | Dasun | 2 | T093, T101 | `Task/T096-repo-final` | Repository-wide |
| T097 | SP07 | Product lane bug fixes | Blocked | Pawani | 3 | T082 | `Task/T097-product-fixes` | Product data |
| T099 | SP07 | Demo data and fixtures | Blocked | Pawani | 2 | T097 | `Task/T099-demo-data` | Product data |
| T100 | SP07 | Platform and pipeline bug fixes | Blocked | Varminsiva | 3 | T082 | `Task/T100-platform-fixes` | Backend API |
| T101 | SP07 | Deployment verification (redeploy, backup and restore) | Blocked | Varminsiva | 2 | T086 | `Task/T101-deployment-verification` | CI and infrastructure |
| T103 | SP07 | Application UI bug fixes | Blocked | Isira | 3 | T082 | `Task/T103-ui-fixes` | Mobile UI |
| T104 | SP07 | Onboarding and in-app help | Blocked | Isira | 2 | T090 | `Task/T104-in-app-help` | Mobile UI |

---

## Overall task diagram

All 95 tasks with every dependency in one view: circles carry the task ID only, circle colour shows
the owner (see legend), dashed horizontal lines separate the sprints, solid arrows run from a
dependency task to the task that depends on it, and dashed arrows mark (SS) start-together
contracts.

![Overall task dependency diagram](diagrams/tasks-overall.svg) ([PNG copy](diagrams/tasks-overall.png))
