# NexLens: Task Plan

Project completion target: 28 February 2027. Sprints are 14 days (weekends included).

Statuses below are the snapshot of 2026-12-06 (SP00 and SP01 done; unblocked SP02 tasks ready).

**Interactive view:** open [task.html](task.html) in a browser — it renders this board as a
visual task map with dependency chains, search and status filters (serve `docs/` over a local
web server, e.g. `python -m http.server`, to read the live board; opened directly via file://
it shows its embedded snapshot).

## Conventions

- **ID:** Task ID (`T001`, `T002`, ...), numbered sequentially without gaps. If a task is removed, renumber the remaining tasks and update dependencies and branch names. Dependencies refer to these IDs.
- **Sprint:** The sprint the task is planned in (see the sprint reference below).
- **Status:**
  - `Blocked`: dependency tasks are not completed, or the task is not in the current sprint yet.
  - `Ready`: all dependency tasks are completed and the task is in the current sprint.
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
| T001 | SP00 | Repository setup and branch protection | Done | Dasun | 1 | None | `Task/T001-repo-setup` | Repository-wide |
| T002 | SP00 | CI pipeline (lint, test, coverage gate) | Done | Dasun | 2 | T001 | `Task/T002-ci-pipeline` | CI and infrastructure |
| T003 | SP00 | Product API smoke tests (Open Food Facts, Open Library) | Done | Pawani | 1 | None | `Task/T003-product-api-check` | Product data |
| T004 | SP00 | Platform API smoke tests (Pl@ntNet, Gemini, Supabase, hosting) | Done | Varminsiva | 1 | None | `Task/T004-platform-api-check` | Platform services |
| T005 | SP00 | Result schema and pipeline interface draft | Done | Varminsiva | 2 | None | `Task/T005-contract-draft` | API contracts |
| T006 | SP00 | Flutter project scaffold | Done | Isira | 1 | T001 | `Task/T006-flutter-scaffold` | Mobile app shell |
| T007 | SP01 | Router output contract v1 | Done | Dasun | 1 | T005, T014 (SS) | `Task/T007-router-contract` | API contracts |
| T008 | SP01 | Label schema and labelling tool setup | Done | Dasun | 2 | None | `Task/T008-labelling-setup` | Dataset and labelling |
| T009 | SP01 | Evaluation harness (accuracy, confusion matrix, latency) | Done | Dasun | 3 | T008 | `Task/T009-eval-harness` | Evaluation |
| T010 | SP01 | Dataset batch 1 (first 50 images) | Done | Dasun | 3 | T008 | `Task/T010-dataset-batch1` | Dataset and labelling |
| T011 | SP01 | Barcode decoding and checksum validation | Done | Pawani | 3 | T006 | `Task/T011-barcode-decode` | Product data |
| T012 | SP01 | Open Food Facts and Open Library clients with fixtures | Done | Pawani | 3 | T003 | `Task/T012-product-clients` | Product data |
| T013 | SP01 | Encrypted local database schema | Done | Isira | 3 | T006 | `Task/T013-local-db` | Mobile local data |
| T014 | SP01 | Pipeline interface and registry | Done | Varminsiva | 2 | T005, T007 (SS) | `Task/T014-pipeline-interface` | API contracts |
| T015 | SP01 | Supabase setup (auth, tables, RLS, storage) | Done | Varminsiva | 2 | T004 | `Task/T015-supabase-setup` | Backend database |
| T016 | SP01 | API proxy skeleton and Gemini client | Done | Varminsiva | 3 | T004, T014 | `Task/T016-api-proxy` | Backend API |
| T017 | SP01 | On-device OCR baseline for the text lane | Done | Pawani | 2 | T014, T016 | `Task/T017-text-ocr` | Text pipeline |
| T018 | SP01 | Design system and Flutter theme | Done | Isira | 3 | T006 | `Task/T018-design-system` | Mobile shared UI |
| T019 | SP01 | Camera capture screen | Done | Isira | 2 | T018 | `Task/T019-capture-screen` | Mobile capture |
| T020 | SP01 | Result layouts (mock data) and auth screens | Done | Isira | 2 | T018 | `Task/T020-result-auth-ui` | Mobile UI |
| T021 | SP01 | Chat shell with mock responses | Done | Isira | 2 | T018, T020 | `Task/T021-chat-shell` | Mobile UI |
| T020.3 | SP02 | Auth wiring (Supabase sign-in and secure session storage) | Review | Isira | 2 | T015, T020 | `Task/T020.3-auth-wiring` | Mobile UI |
| T022 | SP02 | Deterministic pre-filter router strategy | Review | Dasun | 2 | T007, T011, T017 | `Task/T022-router-prefilter` | Router |
| T023 | SP02 | Vision-model classifier router strategy | Review | Dasun | 3 | T007, T016 | `Task/T023-router-vlm` | Router |
| T024 | SP02 | Confidence threshold and ask-user fallback policy | Review | Dasun | 2 | T022, T023, T009 | `Task/T024-uncertainty-policy` | Router |
| T025 | SP02 | Dataset batch 2 (100 images, second annotator) | Ready | Dasun | 2 | T010 | `Task/T025-dataset-batch2` | Dataset and labelling |
| T026 | SP02 | Product and publication pipeline | Review | Pawani | 3 | T011, T012, T014 | `Task/T026-product-pipeline` | Product data |
| T027 | SP02 | Product cache, offline and failure handling | Blocked | Pawani | 3 | T026, T013 | `Task/T027-product-cache` | Product data |
| T028 | SP02 | Offer enrichment prototype | Blocked | Pawani | 2 | T026 | `Task/T028-offer-prototype` | Product data |
| T029 | SP02 | Text pipeline (transcribe, summarise, explain) | Review | Varminsiva | 3 | T014, T017 | `Task/T029-text-pipeline` | Text pipeline |
| T030 | SP02 | Equation pipeline (parse, solve, explain steps) | Review | Varminsiva | 4 | T014, T016 | `Task/T030-equation-pipeline` | Equation pipeline |
| T031 | SP02 | Recognize endpoint (router plus pipelines) | Review | Varminsiva | 2 | T029, T030, T023 | `Task/T031-recognize-endpoint` | Backend API |
| T032 | SP02 | Recognition flow in the app | Blocked | Isira | 2 | T031, T019 | `Task/T032-recognition-flow` | Mobile app flow |
| T033 | SP02 | Live text, equation and product result screens | Blocked | Isira | 3 | T032, T026, T029, T030, T020 | `Task/T033-live-result-ui` | Mobile UI |
| T034 | SP02 | Uncertainty UI (domain chooser) | Blocked | Isira | 2 | T032, T024 (SS) | `Task/T034-uncertainty-ui` | Mobile UI |
| T035 | SP02 | History screen | Blocked | Isira | 2 | T032, T013 | `Task/T035-history-screen` | Mobile local data |
| T036 | SP03 | Router baseline evaluation run 1 | Blocked | Dasun | 2 | T022, T023, T024, T025, T009 | `Task/T036-router-eval-run1` | Evaluation |
| T037 | SP03 | Training data preparation and augmentation | Blocked | Dasun | 2 | T025, T044 | `Task/T037-training-data-prep` | AI models |
| T038 | SP03 | Domain classifier v0 | Blocked | Dasun | 3 | T025, T037 (SS) | `Task/T038-classifier-v0` | AI models |
| T039 | SP03 | Local vector store and history embeddings | Blocked | Pawani | 3 | T013, T035 | `Task/T039-semantic-store` | Mobile local data |
| T040 | SP03 | Offer enrichment | Blocked | Pawani | 2 | T028 | `Task/T040-offer-enrichment` | Product data |
| T041 | SP03 | Product fixtures and tests | Blocked | Pawani | 2 | T026, T027 | `Task/T041-product-tests` | Testing |
| T042 | SP03 | Food pipeline | Blocked | Varminsiva | 2 | T014, T031 | `Task/T042-food-pipeline` | Food pipeline |
| T043 | SP03 | Flora and fauna pipeline | Blocked | Varminsiva | 2 | T014, T031 | `Task/T043-flora-fauna-pipeline` | Flora and fauna pipeline |
| T044 | SP03 | Consent flow and training-image upload | Blocked | Varminsiva | 2 | T015 | `Task/T044-training-upload` | Privacy and security |
| T045 | SP03 | Per-request cost and latency logging | Blocked | Varminsiva | 1 | T031 | `Task/T045-cost-tracking` | Backend API |
| T046 | SP03 | Conversation layer v1 (grounded answers) | Blocked | Isira | 3 | T032, T042, T043 | `Task/T046-conversation-layer` | Conversation |
| T047 | SP03 | Chat wiring and persistence boundary | Blocked | Isira | 2 | T046, T021, T034, T035 | `Task/T047-chat-wiring` | Conversation |
| T048 | SP03 | Live food and flora/fauna result screens | Blocked | Isira | 2 | T042, T043, T033 | `Task/T048-food-flora-ui` | Mobile UI |
| T049 | SP04 | INT8 quantized classifier and device benchmark | Blocked | Dasun | 2 | T038 | `Task/T049-quantized-classifier` | AI models |
| T050 | SP04 | Classifier fine-tune v1 | Blocked | Dasun | 2 | T037, T038, T044 | `Task/T050-finetune-v1` | AI models |
| T051 | SP04 | Model cascade v1 (edge first, cloud on low confidence) | Blocked | Dasun | 3 | T049, T023, T045 | `Task/T051-model-cascade` | Router |
| T052 | SP04 | Final evaluation dataset (200 images) | Blocked | Dasun | 2 | T025 | `Task/T052-dataset-final` | Dataset and labelling |
| T053 | SP04 | Unknown-barcode fallback from packaging text | Blocked | Pawani | 3 | T026, T017 | `Task/T053-unknown-barcode-fallback` | Product data |
| T054 | SP04 | Product comparison logic | Blocked | Pawani | 3 | T040, T026 | `Task/T054-product-comparison` | Product data |
| T055 | SP04 | Semantic search over history | Blocked | Pawani | 3 | T039 | `Task/T055-semantic-search` | Mobile local data |
| T056 | SP04 | Multilingual text (language ID, OCR, translation) | Blocked | Varminsiva | 3 | T029 | `Task/T056-multilingual-text` | Text pipeline |
| T057 | SP04 | Perspective-corrected document scanning | Blocked | Varminsiva | 3 | T029, T019 | `Task/T057-document-scanning` | Text pipeline |
| T058 | SP04 | Proxy deployment, environments and rate limits | Blocked | Varminsiva | 2 | T031, T045 | `Task/T058-proxy-deployment` | CI and infrastructure |
| T059 | SP04 | Text-to-speech with language voices | Blocked | Isira | 2 | T048, T056 (SS) | `Task/T059-tts` | Mobile UI |
| T060 | SP04 | Result export (JSON, PDF) | Blocked | Isira | 2 | T048, T035 | `Task/T060-result-export` | Mobile UI |
| T061 | SP04 | Comparison and search UI | Blocked | Isira | 3 | T054, T055 | `Task/T061-comparison-search-ui` | Mobile UI |
| T062 | SP04 | Usability round 1 fixes | Blocked | Isira | 2 | T047, T048 | `Task/T062-usability-fixes` | Mobile UI |
| T063 | SP05 | Multi-label routing | Blocked | Dasun | 3 | T051, T024 | `Task/T063-multi-label-routing` | Router |
| T064 | SP05 | Cascade integration with cost thresholds | Blocked | Dasun | 3 | T051, T049, T058 | `Task/T064-cascade-integration` | Router |
| T065 | SP05 | Router evaluation run 3 (strategies, cost vs accuracy) | Blocked | Dasun | 3 | T063, T064, T052 | `Task/T065-router-eval-run3` | Evaluation |
| T066 | SP05 | Multi-image evidence for products | Blocked | Pawani | 3 | T053, T070 (SS) | `Task/T066-multi-image-evidence` | Product data |
| T067 | SP05 | Offline mode (cache, queue, offline states) | Blocked | Pawani | 3 | T027, T053 | `Task/T067-offline-mode` | Product data |
| T068 | SP05 | History re-query with semantic search | Blocked | Pawani | 2 | T055, T061 | `Task/T068-history-requery` | Mobile local data |
| T069 | SP05 | Continuous video (sampling, stable frames, throttling) | Blocked | Varminsiva | 3 | T049, T058 | `Task/T069-continuous-video` | Video pipeline |
| T070 | SP05 | Multi-image reasoning endpoint | Blocked | Varminsiva | 3 | T031, T046 | `Task/T070-multi-image-backend` | Backend API |
| T071 | SP05 | On-device privacy scrubbing and security review | Blocked | Varminsiva | 3 | T044, T019 | `Task/T071-privacy-scrubbing` | Privacy and security |
| T072 | SP05 | Video mode with freeze frame | Blocked | Isira | 3 | T069 (SS), T019 | `Task/T072-video-mode` | Mobile UI |
| T073 | SP05 | Multi-image capture and multi-label result UI | Blocked | Isira | 2 | T070, T063 | `Task/T073-multi-image-ui` | Mobile UI |
| T074 | SP05 | Conversation over multi-image and multi-label results | Blocked | Isira | 2 | T047, T073 | `Task/T074-conversation-multicontext` | Conversation |
| T075 | SP05 | UX polish (accessibility, error and offline states) | Blocked | Isira | 2 | T062, T067 (SS) | `Task/T075-ux-polish` | Mobile UI |
| T076 | SP06 | Final evaluation run (200 images) | Blocked | Dasun | 3 | T065, T052 | `Task/T076-final-evaluation` | Evaluation |
| T077 | SP06 | Model finalisation and versioning | Blocked | Dasun | 2 | T050, T064 | `Task/T077-model-finalisation` | AI models |
| T078 | SP06 | Release candidate RC1 and regression suite | Blocked | Dasun | 3 | T077, T083, T086 | `Task/T078-release-candidate` | Release |
| T079 | SP06 | Product lane end-to-end tests | Blocked | Pawani | 3 | T067 | `Task/T079-product-e2e-tests` | Testing |
| T080 | SP06 | Product comparison and offer polish | Blocked | Pawani | 2 | T054, T061 | `Task/T080-product-polish` | Product data |
| T081 | SP06 | Low-spec device performance tuning | Blocked | Pawani | 3 | T067, T068, T069 | `Task/T081-lowspec-performance` | Performance |
| T082 | SP06 | API resilience (timeouts, retries, circuit breaker) | Blocked | Varminsiva | 3 | T058, T069 | `Task/T082-api-resilience` | Backend API |
| T083 | SP06 | Pipeline integration tests (five domains, multi-lane) | Blocked | Varminsiva | 4 | T063, T069, T070 | `Task/T083-pipeline-integration-tests` | Testing |
| T084 | SP06 | Usability round 2 fixes | Blocked | Isira | 2 | T075, T062 | `Task/T084-usability-round2` | Mobile UI |
| T085 | SP06 | Final UI consistency pass | Blocked | Isira | 3 | T072, T073 | `Task/T085-ui-final` | Mobile UI |
| T086 | SP06 | Widget and integration tests (coverage at least 80%) | Blocked | Isira | 3 | T079, T083 | `Task/T086-test-coverage` | Testing |
| T087 | SP07 | Release-blocker fixes | Blocked | Dasun | 4 | T078 | `Task/T087-release-blockers` | Release |
| T088 | SP07 | Signed APK, GitHub Release v1.0 and tag | Blocked | Dasun | 2 | T087, T090, T092, T093, T094 | `Task/T088-release-v1` | Release |
| T089 | SP07 | README, setup and deployment guide, repo cleanup | Blocked | Dasun | 2 | T087, T093 | `Task/T089-repo-final` | Repository-wide |
| T090 | SP07 | Product lane bug fixes | Blocked | Pawani | 3 | T078 | `Task/T090-product-fixes` | Product data |
| T091 | SP07 | Demo data and fixtures | Blocked | Pawani | 2 | T090 | `Task/T091-demo-data` | Product data |
| T092 | SP07 | Platform and pipeline bug fixes | Blocked | Varminsiva | 3 | T078 | `Task/T092-platform-fixes` | Backend API |
| T093 | SP07 | Deployment verification (redeploy, backup and restore) | Blocked | Varminsiva | 2 | T082 | `Task/T093-deployment-verification` | CI and infrastructure |
| T094 | SP07 | Application UI bug fixes | Blocked | Isira | 3 | T078 | `Task/T094-ui-fixes` | Mobile UI |
| T095 | SP07 | Onboarding and in-app help | Blocked | Isira | 2 | T085 | `Task/T095-in-app-help` | Mobile UI |
