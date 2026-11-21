# NexLens: Sprint Plan

| | |
|---|---|
| **Project** | NexLens, Context-Aware Visual Recognition Assistant (Team Cyclops) |
| **Document** | Sprint Plan and Task Breakdown |
| **Version / Status** | 1.1 / Draft |
| **Date** | 21 November 2026 |
| **Project completion target** | 28 February 2027 |

---

## 1. Conventions

- **Sprint length:** 2 weeks (10 working days). Sprint IDs run `SP00` to `SP07`.
- **Scope of this plan:** Repository work only. Reports, presentations, demo videos and other documents are produced outside GitHub and have no task or branch here.
- **Task ID:** `T###`. IDs are permanent and never reused, so the numbering may skip. Dependencies refer to these IDs.
- **Owner:** Placeholder members `A`, `B`, `C`, `D`, to be replaced with real names.
- **Dependency:** "Depends on" lists tasks that must be merged (or at least agreed as a draft) first. `(SS)` means the tasks start together and agree a shared contract.
- **Branching:** One task is one branch, containing only that task's changes.
  - Name format: `Task/T<ID>-<feature-name>`, for example `Task/T010-labelling-setup`.
  - The branch name contains no sprint and no member ID.
  - Each branch is merged into `develop` by pull request with at least 1 reviewer.
- **Sprint release:** At sprint end `develop` is merged into `main` and tagged `v<sprint>`, for example `v1`.
- **Definition of Done:** Code reviewed and merged, tests passing in CI, coverage gate met.

---

## 2. Sprint Overview

| Sprint ID | Name | Dates | Short description |
|---|---|---|---|
| SP00 | Setup | 19 Nov – 22 Nov 2026 | Repository, CI, API smoke tests, draft contracts, app scaffold |
| SP01 | Walking Skeleton | 23 Nov – 4 Dec 2026 | UI demo on mock data, frozen contracts, pipeline interface, backend base, dataset started |
| SP02 | Router v1 and First Lanes | 7 Dec – 18 Dec 2026 | Router with uncertainty path; text, equation and product lanes wired end to end |
| SP03 | All Five Domains and Grounded Chat | 21 Dec 2026 – 1 Jan 2027 | Food and flora/fauna lanes, conversation layer, router baseline (reduced capacity) |
| SP04 | Extended Features I | 4 Jan – 15 Jan 2027 | On-device model, cascade, multilingual, document scanning, comparison, search, speech, export |
| SP05 | Extended Features II | 18 Jan – 29 Jan 2027 | Video, multi-image, multi-label routing, offline mode, privacy scrubbing |
| SP06 | Integration and Evaluation | 1 Feb – 12 Feb 2027 | Final evaluation, integration tests, release candidate, **feature freeze 12 Feb** |
| SP07 | Hardening and Release | 15 Feb – 26 Feb 2027 | Bug fixes only, v1.0 release, repository finalisation |
| Buffer | Contingency | 27 Feb – 28 Feb 2027 | Reserved for slippage only |

---

## 3. Sprint Details

### SP00: Setup (19 Nov – 22 Nov 2026)

**Goal:** Repository, CI, API smoke tests, draft contracts and the app scaffold are ready.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T001 | Repository setup | Create repo, branch protection, PR template, CODEOWNERS | A | `Task/T001-repo-setup` | None |
| T002 | CI pipeline | GitHub Actions for lint, test and coverage gate | A | `Task/T002-ci-pipeline` | T001 |
| T004 | Product API check | Smoke-test scripts for Open Food Facts and Open Library (reachability, limits) | B | `Task/T004-product-api-check` | None |
| T005 | Platform API check | Smoke-test scripts for Pl@ntNet, Gemini, Supabase and hosting | C | `Task/T005-platform-api-check` | None |
| T006 | Contract draft v0 | Draft unified result schema and pipeline interface | C | `Task/T006-contract-draft` | None |
| T007 | Flutter scaffold | Project skeleton, folder structure, lint rules | D | `Task/T007-flutter-scaffold` | T001 |

**Task dependencies (SP00)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP00 task dependency diagram](../diagrams/sp00.svg)

---

### SP01: Walking Skeleton (23 Nov – 4 Dec 2026)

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

---

### SP02: Router v1 and First Lanes (7 Dec – 18 Dec 2026)

**Goal:** Router v1 with an uncertainty path; text, equation and product lanes working end to end, with the UI wired to live data.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T024 | Deterministic pre-filter | Barcode and text detection pre-filter strategy | A | `Task/T024-router-prefilter` | T009, T013, T019 |
| T025 | VLM classifier strategy | Vision-model domain classifier with structured output and confidence | A | `Task/T025-router-vlm` | T009, T018 |
| T026 | Uncertainty policy | Confidence threshold and ask-user fallback rules | A | `Task/T026-uncertainty-policy` | T024, T025, T011 |
| T027 | Dataset batch 2 | Extend to 100 labelled images, second annotator | A | `Task/T027-dataset-batch2` | T012 |
| T028 | Product pipeline | Product and publication results on the common interface | B | `Task/T028-product-pipeline` | T013, T014, T016 |
| T029 | Product cache and offline | Caching, offline behaviour, rate-limit and failure handling | B | `Task/T029-product-cache` | T028, T015 |
| T030 | Offer prototype | Select and prototype offer-enrichment source | B | `Task/T030-offer-prototype` | T028 |
| T031 | Text pipeline | Transcription, summary and explanation | C | `Task/T031-text-pipeline` | T016, T019 |
| T032 | Equation pipeline | Expression parsing, symbolic solver, step-by-step explanation | C | `Task/T032-equation-pipeline` | T016, T018 |
| T033 | Recognize endpoint | Single endpoint wiring router and registered pipelines | C | `Task/T033-recognize-endpoint` | T031, T032, T025 |
| T034 | Recognition flow | Wire capture, router, pipeline and result in the app | D | `Task/T034-recognition-flow` | T033, T021 |
| T035 | Live result screens | Connect text, equation and product result screens to live data | D | `Task/T035-live-result-ui` | T034, T028, T031, T032, T022 |
| T036 | Uncertainty UI | Domain chooser prompt when router is unresolved | D | `Task/T036-uncertainty-ui` | T034, T026 (SS) |
| T037 | History screen | History list and detail from the local database | D | `Task/T037-history-screen` | T034, T015 |

**Task dependencies (SP02)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP02 task dependency diagram](../diagrams/sp02.svg)

---

### SP03: All Five Domains and Grounded Chat (21 Dec 2026 – 1 Jan 2027)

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

---

### SP04: Extended Features I (4 Jan – 15 Jan 2027)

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

---

### SP05: Extended Features II (18 Jan – 29 Jan 2027)

**Goal:** Video, multi-image, multi-label routing, cascade integration, offline mode and privacy scrubbing.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T066 | Multi-label routing | Return and dispatch several domains for one image | A | `Task/T066-multi-label-routing` | T054, T026 |
| T067 | Cascade integration | Integrate cascade with cost thresholds and logging | A | `Task/T067-cascade-integration` | T054, T052, T061 |
| T068 | Router evaluation run 3 | Compare all strategies; cost vs accuracy; prompt-vs-auto threshold | A | `Task/T068-router-eval-run3` | T066, T067, T055 |
| T069 | Multi-image evidence | Combine several photos of one product | B | `Task/T069-multi-image-evidence` | T056, T073 (SS) |
| T070 | Offline mode | Cached data, queued requests, offline states | B | `Task/T070-offline-mode` | T029, T056 |
| T071 | History re-query | Re-query past results using semantic search | B | `Task/T071-history-requery` | T058, T064 |
| T072 | Continuous video | Frame sampling, stable-frame selection, request throttling | C | `Task/T072-continuous-video` | T052, T061 |
| T073 | Multi-image backend | Multi-image reasoning endpoint | C | `Task/T073-multi-image-backend` | T033, T048 |
| T074 | Privacy scrubbing | On-device removal of sensitive content before upload; security review | C | `Task/T074-privacy-scrubbing` | T046, T021 |
| T075 | Video mode | Live recognition mode with freeze frame | D | `Task/T075-video-mode` | T072 (SS), T021 |
| T076 | Multi-image and multi-label UI | Capture and presentation for multiple images and domains | D | `Task/T076-multi-image-ui` | T073, T066 |
| T077 | Multi-context conversation | Grounded chat over multi-image and multi-label results | D | `Task/T077-conversation-multicontext` | T049, T076 |
| T078 | UX polish | Accessibility, error and offline states | D | `Task/T078-ux-polish` | T065, T070 (SS) |

**Task dependencies (SP05)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP05 task dependency diagram](../diagrams/sp05.svg)

---

### SP06: Integration and Evaluation (1 Feb – 12 Feb 2027)

**Goal:** Final evaluation, all features merged, release candidate. **Feature freeze on 12 Feb.** Merge everything to `develop` by 10 Feb.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T079 | Final evaluation run | 200-image run: confusion matrices, cost, latency | A | `Task/T079-final-evaluation` | T068, T055 |
| T081 | Model finalisation | Final model selection and versioning | A | `Task/T081-model-finalisation` | T053, T067 |
| T082 | Release candidate | RC1 build and regression suite | A | `Task/T082-release-candidate` | T081, T088, T091 |
| T083 | Product end-to-end tests | Product lane tests with failure injection | B | `Task/T083-product-e2e-tests` | T070 |
| T084 | Product polish | Comparison and offer refinements | B | `Task/T084-product-polish` | T057, T064 |
| T085 | Low-spec performance | Memory and speed tuning on the low-spec device | B | `Task/T085-lowspec-performance` | T070, T071, T072 |
| T086 | API resilience | Timeouts, retries, circuit breaker | C | `Task/T086-api-resilience` | T061, T072 |
| T088 | Pipeline integration tests | Five domains plus multi-lane tests | C | `Task/T088-pipeline-integration-tests` | T066, T072, T073 |
| T089 | Usability round 2 | Second round of tests and fixes | D | `Task/T089-usability-round2` | T078, T065 |
| T090 | Final UI pass | Consistency and polish | D | `Task/T090-ui-final` | T075, T076 |
| T091 | Test coverage | Complete widget and integration tests, coverage at least 80% | D | `Task/T091-test-coverage` | T083, T088 |

**Task dependencies (SP06)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP06 task dependency diagram](../diagrams/sp06.svg)

---

### SP07: Hardening and Release (15 Feb – 26 Feb 2027)

**Goal:** Bug fixes only, no new features. Release v1.0 and finalise the repository.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T093 | Release blockers | Triage and fix release-blocking bugs | A | `Task/T093-release-blockers` | T082 |
| T094 | Release v1.0 | Signed APK, GitHub Release, tag | A | `Task/T094-release-v1` | T093, T097, T100, T101, T103 |
| T096 | Repository final | README, setup and deployment guide, repo cleanup | A | `Task/T096-repo-final` | T093, T101 |
| T097 | Product lane fixes | Bug fixes in product and data lane | B | `Task/T097-product-fixes` | T082 |
| T099 | Demo data | Fixtures and sample data for demos | B | `Task/T099-demo-data` | T097 |
| T100 | Platform fixes | Bug fixes in platform and pipelines | C | `Task/T100-platform-fixes` | T082 |
| T101 | Deployment verification | Redeploy from scratch, backup and restore test | C | `Task/T101-deployment-verification` | T086 |
| T103 | UI fixes | Bug fixes in the application | D | `Task/T103-ui-fixes` | T082 |
| T104 | In-app help | Onboarding and in-app help text | D | `Task/T104-in-app-help` | T090 |

**Task dependencies (SP07)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP07 task dependency diagram](../diagrams/sp07.svg)
