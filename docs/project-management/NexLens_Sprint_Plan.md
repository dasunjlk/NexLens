# NexLens: Sprint Plan

---

## 1. Conventions

- **Sprint length:** 14 days (2 weeks, weekends included). Sprint IDs run `SP00` to `SP07`.
- **Scope of this plan:** Repository work only. Reports, presentations, demo videos and other documents are produced outside GitHub and have no task or branch here.
- **Task ID:** `T###`, numbered sequentially without gaps. If a task is removed, renumber the remaining tasks and update dependencies and branch names. Dependencies refer to these IDs.
- **Owner:** Placeholder members `A`, `B`, `C`, `D`, to be replaced with real names.
- **Dependency:** "Depends on" lists tasks that must be merged (or at least agreed as a draft) first. `(SS)` means the tasks start together and agree a shared contract.
- **Branching:** One task is one branch, containing only that task's changes.
  - Name format: `Task/T<ID>-<feature-name>`, for example `Task/T008-labelling-setup`.
  - The branch name contains no sprint and no member ID.
  - Each branch is merged into `develop` by pull request with at least 1 reviewer.
- **Sprint release:** At sprint end `develop` is merged into `main` and tagged `v<sprint>`, for example `v1`.
- **Definition of Done:** Code reviewed and merged, tests passing in CI, coverage gate met.

---

## 2. Sprint Overview

| Sprint ID | Name | Dates | Short description |
|---|---|---|---|
| SP00 | Setup | 19 Nov – 23 Nov 2026 | Repository, CI, API smoke tests, draft contracts, app scaffold |
| SP01 | Walking Skeleton | 24 Nov – 7 Dec 2026 | UI demo on mock data, frozen contracts, pipeline interface, backend base, dataset started |
| SP02 | Router v1 and First Lanes | 8 Dec – 21 Dec 2026 | Router with uncertainty path; text, equation and product lanes wired end to end |
| SP03 | All Five Domains and Grounded Chat | 22 Dec 2026 – 4 Jan 2027 | Food and flora/fauna lanes, conversation layer, router baseline (reduced capacity) |
| SP04 | Extended Features I | 5 Jan – 18 Jan 2027 | On-device model, cascade, multilingual, document scanning, comparison, search, speech, export |
| SP05 | Extended Features II | 19 Jan – 1 Feb 2027 | Video, multi-image, multi-label routing, offline mode, privacy scrubbing |
| SP06 | Integration and Evaluation | 2 Feb – 15 Feb 2027 | Final evaluation, integration tests, release candidate, **feature freeze 15 Feb** |
| SP07 | Hardening and Release | 16 Feb – 28 Feb 2027 | Bug fixes only, v1.0 release, repository finalisation |

---

## 3. Sprint Details

### SP00: Setup (19 Nov – 23 Nov 2026)

**Goal:** Repository, CI, API smoke tests, draft contracts and the app scaffold are ready.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T001 | Repository setup | Create repo, branch protection, PR template, CODEOWNERS | A | `Task/T001-repo-setup` | None |
| T002 | CI pipeline | GitHub Actions for lint, test and coverage gate | A | `Task/T002-ci-pipeline` | T001 |
| T003 | Product API check | Smoke-test scripts for Open Food Facts and Open Library (reachability, limits) | B | `Task/T003-product-api-check` | None |
| T004 | Platform API check | Smoke-test scripts for Pl@ntNet, Gemini, Supabase and hosting | C | `Task/T004-platform-api-check` | None |
| T005 | Contract draft v0 | Draft unified result schema and pipeline interface | C | `Task/T005-contract-draft` | None |
| T006 | Flutter scaffold | Project skeleton, folder structure, lint rules | D | `Task/T006-flutter-scaffold` | T001 |

**Task dependencies (SP00)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP00 task dependency diagram](../diagrams/sp00.svg)


**Task dependencies (SP00)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP00 task dependency diagram](../diagrams/00.svg)

---

### SP01: Walking Skeleton (24 Nov – 7 Dec 2026)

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

---

### SP02: Router v1 and First Lanes (8 Dec – 21 Dec 2026)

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

---

### SP03: All Five Domains and Grounded Chat (22 Dec 2026 – 4 Jan 2027)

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

---

### SP04: Extended Features I (5 Jan – 18 Jan 2027)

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

---

### SP05: Extended Features II (19 Jan – 1 Feb 2027)

**Goal:** Video, multi-image, multi-label routing, cascade integration, offline mode and privacy scrubbing.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T063 | Multi-label routing | Return and dispatch several domains for one image | A | `Task/T063-multi-label-routing` | T051, T024 |
| T064 | Cascade integration | Integrate cascade with cost thresholds and logging | A | `Task/T064-cascade-integration` | T051, T049, T058 |
| T065 | Router evaluation run 3 | Compare all strategies; cost vs accuracy; prompt-vs-auto threshold | A | `Task/T065-router-eval-run3` | T063, T064, T052 |
| T066 | Multi-image evidence | Combine several photos of one product | B | `Task/T066-multi-image-evidence` | T053, T070 (SS) |
| T067 | Offline mode | Cached data, queued requests, offline states | B | `Task/T067-offline-mode` | T027, T053 |
| T068 | History re-query | Re-query past results using semantic search | B | `Task/T068-history-requery` | T055, T061 |
| T069 | Continuous video | Frame sampling, stable-frame selection, request throttling | C | `Task/T069-continuous-video` | T049, T058 |
| T070 | Multi-image backend | Multi-image reasoning endpoint | C | `Task/T070-multi-image-backend` | T031, T046 |
| T071 | Privacy scrubbing | On-device removal of sensitive content before upload; security review | C | `Task/T071-privacy-scrubbing` | T044, T019 |
| T072 | Video mode | Live recognition mode with freeze frame | D | `Task/T072-video-mode` | T069 (SS), T019 |
| T073 | Multi-image and multi-label UI | Capture and presentation for multiple images and domains | D | `Task/T073-multi-image-ui` | T070, T063 |
| T074 | Multi-context conversation | Grounded chat over multi-image and multi-label results | D | `Task/T074-conversation-multicontext` | T047, T073 |
| T075 | UX polish | Accessibility, error and offline states | D | `Task/T075-ux-polish` | T062, T067 (SS) |

**Task dependencies (SP05)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP05 task dependency diagram](../diagrams/sp05.svg)


**Task dependencies (SP05)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP05 task dependency diagram](../diagrams/05.svg)

---

### SP06: Integration and Evaluation (2 Feb – 15 Feb 2027)

**Goal:** Final evaluation, all features merged, release candidate. **Feature freeze on 15 Feb.** Merge everything to `develop` by 13 Feb.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T076 | Final evaluation run | 200-image run: confusion matrices, cost, latency | A | `Task/T076-final-evaluation` | T065, T052 |
| T077 | Model finalisation | Final model selection and versioning | A | `Task/T077-model-finalisation` | T050, T064 |
| T078 | Release candidate | RC1 build and regression suite | A | `Task/T078-release-candidate` | T077, T083, T086 |
| T079 | Product end-to-end tests | Product lane tests with failure injection | B | `Task/T079-product-e2e-tests` | T067 |
| T080 | Product polish | Comparison and offer refinements | B | `Task/T080-product-polish` | T054, T061 |
| T081 | Low-spec performance | Memory and speed tuning on the low-spec device | B | `Task/T081-lowspec-performance` | T067, T068, T069 |
| T082 | API resilience | Timeouts, retries, circuit breaker | C | `Task/T082-api-resilience` | T058, T069 |
| T083 | Pipeline integration tests | Five domains plus multi-lane tests | C | `Task/T083-pipeline-integration-tests` | T063, T069, T070 |
| T084 | Usability round 2 | Second round of tests and fixes | D | `Task/T084-usability-round2` | T075, T062 |
| T085 | Final UI pass | Consistency and polish | D | `Task/T085-ui-final` | T072, T073 |
| T086 | Test coverage | Complete widget and integration tests, coverage at least 80% | D | `Task/T086-test-coverage` | T079, T083 |

**Task dependencies (SP06)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP06 task dependency diagram](../diagrams/sp06.svg)


**Task dependencies (SP06)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP06 task dependency diagram](../diagrams/06.svg)

---

### SP07: Hardening and Release (16 Feb – 28 Feb 2027)

**Goal:** Bug fixes only, no new features. Release v1.0 and finalise the repository.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T087 | Release blockers | Triage and fix release-blocking bugs | A | `Task/T087-release-blockers` | T078 |
| T088 | Release v1.0 | Signed APK, GitHub Release, tag | A | `Task/T088-release-v1` | T087, T090, T092, T093, T094 |
| T089 | Repository final | README, setup and deployment guide, repo cleanup | A | `Task/T089-repo-final` | T087, T093 |
| T090 | Product lane fixes | Bug fixes in product and data lane | B | `Task/T090-product-fixes` | T078 |
| T091 | Demo data | Fixtures and sample data for demos | B | `Task/T091-demo-data` | T090 |
| T092 | Platform fixes | Bug fixes in platform and pipelines | C | `Task/T092-platform-fixes` | T078 |
| T093 | Deployment verification | Redeploy from scratch, backup and restore test | C | `Task/T093-deployment-verification` | T082 |
| T094 | UI fixes | Bug fixes in the application | D | `Task/T094-ui-fixes` | T078 |
| T095 | In-app help | Onboarding and in-app help text | D | `Task/T095-in-app-help` | T085 |

**Task dependencies (SP07)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP07 task dependency diagram](../diagrams/sp07.svg)
