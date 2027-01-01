# Changelog

App releases are tagged `v<sprint>` at sprint end [Sprint Plan §1]; release notes per release are
also delivered with the APK [SRS §2.6 Release notes].

## [Unreleased] — SP03 (T039, #52)

### Added
- Added `VectorStore`, `HistoryVectorEntry`, `VectorSearchMatch`, `VectorSourceType`, L2 normalization/cosine similarity helpers, and `InMemoryVectorStore` (`app/lib/data/local/vector_store.dart`).
- Added `ObjectBoxVectorStore` and `HistoryVectorRecord` entity with 384-dimensional HNSW cosine index (`app/lib/data/local/objectbox_vector_store.dart`, `app/lib/objectbox.g.dart`, `app/lib/objectbox-model.json`) plus `vectorStoreProvider` and `textEmbeddingServiceProvider` (`app/lib/data/local/vector_store_provider.dart`) (HLD §4.2, §5.4).
- Added `TextEmbeddingService`, `EmbeddingConfig`, `buildIndexableTextFromResult`, `LiteRtTextEmbeddingService` (WordPiece + `tflite_flutter`), `HashingFallbackTextEmbeddingService` (`app/lib/ml/text_embedding_service.dart`), and bundled INT8 MiniLM assets (`app/assets/models/minilm_l6_v2_int8.tflite`, `app/assets/models/minilm_vocab.txt`) (AI/ML §4.4, §5).
- Added `HistorySemanticIndex` (`app/lib/features/history/data/history_semantic_index.dart`) supporting per-profile indexing, capture deletion, model-version stale vector rebuild (`SRS DR-05`), and top-*k* similarity search.
- Added unit tests in `app/test/data/local/vector_store_test.dart`, `app/test/ml/text_embedding_service_test.dart`, and `app/test/features/history/history_semantic_index_test.dart`, plus `docs/learning/T039_Study_Note.md`.

### Changed
- Updated `HistoryRepository` (`app/lib/features/history/data/history_repository.dart`) and `historyRepositoryProvider` (`app/lib/features/history/providers/history_provider.dart`) to index recognition results on save and purge vectors on capture deletion (SRS FR-100).
- Updated `localUserDataCleanerProvider` (`app/lib/features/auth/providers/auth_provider.dart`) to purge all profile vectors on account deletion (SRS FR-07; HLD §7.4).
- Added `objectbox`, `objectbox_flutter_libs`, `tflite_flutter`, and `objectbox_generator` to `app/pubspec.yaml`.

## [Unreleased] — SP03 (T040)

### Added
- Integrated the existing `OfferEnrichmentService` and fixture-backed `MockOfferSource` into `LookupPipeline` after successful product recognition; enrichment failures leave recognition successful with an empty offers list.
- Added an Offers section to `ProductResultCard` that appears only when offers are present, without changing existing product details.
- Added lookup and widget tests for fixture offers, empty offers, provider failure, exactly-once invocation, and existing recognition behavior; documented the work in `docs/learning/T040_Study_Note.md`.

### Changed
- Added JSON conversion to the existing `Offer` model and mapped serialized offer payloads into the product result view.

## [Unreleased] — SP03 (T041)

### Added
- Added reusable Product Lane fixtures for not-found, empty, malformed, and server-error responses; reused the existing product and book fixtures across provider and cache tests.
- Expanded Open Food Facts/Open Library client, provider, pipeline, and cache tests for request failures, parsed model/source metadata, cache states, and stale fallback; documented the work in `docs/learning/T041_Study_Note.md`.

### Changed
- No production behavior changed.

## [Unreleased] — SP03 (T042, #55)

- Added `FoodPipeline` (`backend/app/services/food_pipeline.py`) for `PREPARED_FOOD` recognition returning `dish_name`, `confidence`, `ingredients`, `dietary_notes`, representative `recipe`, and `warnings` in `UnifiedResult.payload`.
- Fixed unconditional `application.state.pipeline_degraded = True` startup bug in `backend/app/main.py` by moving it inside the `EquationPipeline` `except` block.
- Added `recipe` parsing to `FoodRecognitionResult` (`app/lib/features/food/models/food_recognition_result.dart`) and expanded backend unit tests (`backend/tests/test_food_pipeline.py`).

## [Unreleased] — SP02 Hotfix (BUG-036, #204)

### Added
- Added configurable `ImageQualityConfig`, `ImageQualityIssue`, `ImageQualityReport`, `ProcessedCaptureResult`, `ImageProcessor.processWithQuality`, and `ImageProcessor.assessQuality` in `app/lib/features/capture/domain/image_processor.dart` to check mean luminance, 3x3 Laplacian variance (blur), and minimum dimension (SRS FR-17).
- Added `qualityWarning` and `clearQualityWarning` to `CaptureState` / `CaptureNotifier` (`app/lib/features/capture/providers/capture_provider.dart`) and a non-blocking `SnackBar` retake prompt in `CaptureScreen` (`app/lib/features/capture/presentation/capture_screen.dart`).
- Added `isHandwritingDetected` to `OCRResult`, `TextPipeline.handwritingUnsupportedWarning` in `app/lib/features/text/pipeline/services/text_pipeline.dart`, and a warnings banner in `TextResultCard` (`app/lib/features/result/presentation/widgets/text_result_card.dart`) for SRS FR-42.
- Added `ADR-13` in `docs/decisions.md` documenting deferral of automatic image-based handwriting classification until SP03/SP04 classifier/VLM evaluation.
- Added unit and widget tests for dark/blurry/small synthetic images, capture quality warnings, FR-42 handwriting warnings, and `TextResultCard` warning rendering.

## [Unreleased] — SP02 Hotfix (BUG-017, #185)

### Added
- Added `AuthConfig` (`authConfigProvider`), `validatePasswordStrength` (matching `supabase/config.toml`: minimum 8 characters, lowercase, uppercase, and digit), consecutive-failure lockout / HTTP 429 cooldown handling, `requestPasswordReset`, `updateCredentials`, and `deleteAccount` in `app/lib/features/auth/providers/auth_provider.dart` (SRS FR-01, FR-06, FR-07, FR-08; HLD §7.2).
- Added `resetPassword` (`/auth/v1/recover`), `updateCredentials` (`/auth/v1/user`), and `deleteAccount` (`/rest/v1/rpc/delete_own_account`) to `AuthRepository` and `SupabaseAuthRepository` (`app/lib/features/auth/data/auth_repository.dart`).
- Added `delete_own_account` Supabase RPC migration (`supabase/migrations/delete_own_account_rpc.sql`) and `AppDatabase.deleteAllDataForUser` (`app/lib/data/local/app_database.dart`) to remove all local user records and capture image files on account deletion (SRS FR-07; HLD §7.4).
- Added `SettingsScreen` and `PreferencesController` (`app/lib/features/settings/presentation/settings_screen.dart`) supporting password updates, local preferences, sign-out, and full account deletion, wired to `/settings` in `app/lib/main.dart` and `AppNavigation` tab index `2` in `app/lib/features/capture/presentation/capture_screen.dart`.
- Added unit and widget tests for password rules, lockout/429 cooldown, password reset, credential updates, and account deletion cleanup in `app/test/features/auth/` and `app/test/features/settings/settings_screen_test.dart`.

### Changed
- Updated `AuthScreen` (`app/lib/features/auth/presentation/auth_screens.dart`) with registration password-rule guidance, `"Forgot password?"` reset dialog, info banners, and lockout state disabling sign-in.

## [Unreleased] — SP02 (T035, #48)

### Added
- Added `RoutingDecisionLogs` table (`app/lib/data/local/tables.dart`) and bumped `AppDatabase` (`app/lib/data/local/app_database.dart`) to `schemaVersion` 2 with migration, user-scoped history join queries (`getHistoryForUser`), and transactional cascade deletion (`deleteCaptureAndRelated`).
- Added shared `appDatabaseProvider` (`app/lib/data/local/database_provider.dart`).
- Added `HistoryItem`, `HistoryRepository` (`resolveLocalUserId` with JWT `sub` extraction + email/local fallback), and `HistoryNotifier` (`app/lib/features/history/`).
- Added responsive `HistoryScreen` and `HistoryItemCard` (`app/lib/features/history/presentation/`), wired to `/history` in `app/lib/main.dart` and `AppNavigation` tab index `1` in `app/lib/features/capture/presentation/capture_screen.dart`.
- Added unit and widget tests in `app/test/data/local/app_database_test.dart`, `app/test/features/history/history_repository_test.dart`, and `app/test/features/history/history_screen_test.dart`, plus `docs/learning/T035_Study_Note.md`.

### Changed
- Updated `RecognitionNotifier` (`app/lib/features/recognition/providers/recognition_provider.dart`) to persist resolved `Capture` + `RecognitionResult` records and `RoutingDecisionLog` entries to `AppDatabase`, and updated `recognitionLookupPipelineProvider` to reuse `appDatabaseProvider`.

## [Unreleased] — SP02 (T034, #47)

### Added
- Added `GeneralFallbackSheet` (`app/lib/features/recognition/presentation/widgets/general_fallback_sheet.dart`) for `RoutingAction.generalDescriptionOnly` and manual fallback transitions, with optional detected-text preview and manual domain selection.
- Added local `RoutingDecisionLog` recording (`routingLogs`, `lastRoutingLog`) and `detectedTextPreview` to `RecognitionState` and `RecognitionNotifier`.
- Added `docs/learning/T034_Study_Note.md` and expanded widget/unit tests in `app/test/features/recognition/uncertainty_dialog_test.dart`, `app/test/features/recognition/capture_recognition_flow_test.dart`, and `app/test/features/recognition/recognition_provider_test.dart`.

### Changed
- Enhanced `UncertaintyDialog` (`app/lib/features/recognition/presentation/widgets/uncertainty_dialog.dart`) with domain icons/colors, confidence badges, ambiguity-reason subtitles, an expandable `"Choose another domain"` section covering all five `RecognitionDomain` values, and responsive scrollable layout.
- Updated `CaptureScreen` (`app/lib/features/capture/presentation/capture_screen.dart`) to wire `UncertaintyDialog` and `GeneralFallbackSheet` seamlessly.

## [Unreleased] — SP02 (T033, #46)

### Changed
- Connected `TextResultCard`, `EquationResultCard`, and `ProductResultCard` to `UnifiedResult` payloads via `MockTextData.fromResult`, `MockEquationData.fromResult`, and `MockProductData.fromResult` in `app/lib/features/result/domain/mock_result_data.dart`.
- Updated `ProductResultCard` to render network product/cover images with error fallback, distinguish publication records from packaged products, and omit empty barcode/age separators.
- Updated `EquationResultCard` to display step details and wrap long answer values, and updated `TextResultCard` to read optional `translation`/`summary`/`explanation` fields and use theme colors.
- Added widget tests for live `text`, `equation`, `product`, and `publication` result rendering in `app/test/features/result/result_screen_test.dart`.
- Wired local `TextPipeline` and `LookupPipeline` execution into `RecognitionNotifier` (`app/lib/features/recognition/providers/recognition_provider.dart`) when `/v1/recognize` routes to `text` or `packaged_product`, with unit tests in `app/test/features/recognition/recognition_provider_test.dart`.

## [Unreleased] — SP02 (T028, #41)

### Added
- Added the replaceable offer model, result, provider contract, and dependency-injected enrichment service.
- Added fixture-backed `MockOfferSource` data for barcode `5449000000996`, including successful empty results and explicit fixture-load failures.
- Added tests for fixture matching, empty results, fixture errors, provider delegation, and provider failures.

### Changed
- Registered the offer fixture as a Flutter asset; product lookup and T027 cache behavior remain unchanged.

## [Unreleased] — SP02 (T032, #45)

### Added
- Wired camera capture, on-device barcode/OCR perception, `/v1/recognize` routing (with `vision_classifier` fallback), `UncertaintyDialog` disambiguation, and `ResultScreen` navigation in the Flutter app (`app/lib/features/recognition/`, `app/lib/features/capture/presentation/capture_screen.dart`, `app/lib/features/result/presentation/result_screen.dart`), with unit/widget tests in `app/test/features/recognition/` and `docs/learning/T032_Study_Note.md`.

## [Unreleased] — SP02 (T031, #44)

### Added
- Implemented `POST /v1/recognize` endpoint orchestration (`backend/app/routers/recognize.py`) and endpoint unit tests (`backend/tests/test_recognize_endpoint.py`).
- Wired `router_registry`, `pipeline_registry` (with `EquationPipeline` receiving `gemini_client`), and `uncertainty_policy` in `create_app()`.

### Changed
- Updated `RecognizeRequest` validation in `backend/app/schemas/proxy.py` to allow standard JSON payload coercion into nested schema models.

## [Unreleased] — SP02 (T029, #42)

### Added
- Implemented T029 text processing pipeline for OCR-based text understanding.
- Added reading order processing to organize extracted OCR text using text block positioning.
- Added transcription service to convert OCR output into clean readable text.
- Added summarization and explanation services using the existing backend Gemini integration.
- Added on-demand AI processing so summaries and explanations are generated only when requested by the user.
- Added common text pipeline models for transcription, summaries, and explanations.

### Changed
- Extended text processing architecture to support post-OCR analysis workflows.

### Notes
- Reading order processing uses available OCR block-level bounding box information.
- Gemini API calls are handled through the existing backend service; no direct Gemini integration is added to the Flutter client.

## [Unreleased] — SP02 (T026, #39)

### Added
- Product and publication pipeline (T026): implemented `LookupPipeline` (`CommonPipeline` for `RecognitionDomain.packagedProduct` with `PipelineRegistry` support, `UnifiedResult`, `SourceAttribution`, and `BarcodeDecoderService` fallback), `ProductLookupProvider`, `PublicationLookupProvider`, `LookupResult`, `LookupType`, optional `FoodProduct.nutrition`, and unit tests in `app/test/features/lookup/lookup_pipeline_test.dart`.

## [Unreleased] — SP02 (T027, #40)

### Added
- Added cache-first product and publication lookup coordination using the existing Drift `ApiCaches` table, with 7-day product and 30-day publication expiry policies.
- Added stale-cache fallback and structured handling for offline, timeout, HTTP 429, server, invalid-response, and cache-miss outcomes.
- Wired default `LookupPipeline` providers through `CachedLookupRepository` and added integration tests for cache hits, misses, cache updates, and stale fallback.

### Changed
- Consolidated the lookup pipeline, provider adapters, interfaces, and result models under `app/lib/features/product/lookup/`; removed unused provider re-export files.

## [Unreleased] — SP02 (T030, #43)

### Added
- Equation pipeline (T030): implemented `EquationPipeline` in `backend/app/services/equation_pipeline.py` (inheriting `BasePipeline` for `RecognitionDomain.EQUATION`) with expression extraction via `text_context`, `metadata["expression"]`, custom `parser_fn`, or `GeminiClient` (including `image_base64` + `image_mime_type` forwarding and `EQUATION_EXTRACTION_SCHEMA`), SymPy symbolic parsing/solving/simplification (`sympy>=1.13,<2.0`), step-by-step explanations with confirmation prompts, and unit tests in `backend/tests/test_equation_pipeline.py`.

## [Unreleased] — SP03 (T036, #49)

### Added
- Router baseline evaluation run 1 (T036): added `EvalStrategy` adapters (`ml/evaluation/adapters.py`), baseline CLI runner (`ml/scripts/run_baseline_eval.py`), unit tests (`ml/tests/test_eval_adapters.py`, `ml/tests/test_run_baseline_eval.py`), and recorded Run 1 evidence on `ml/datasets/eval_manifest.json` (`docs/evidence/router_eval_run1.json`, `docs/evidence/router_eval_run1.md`, `docs/evidence/predictions_run1/`).

## [Unreleased] — SP02 (T024, #37)

### Added
- Confidence threshold and ask-user fallback policy (T024): implemented `UncertaintyPolicy`, `UncertaintyPolicyConfig`, `UncertaintyDecision`, `RoutingAction`, and `RoutingDecisionLog` in both `backend/app/services/uncertainty_policy.py` and `app/lib/features/router/uncertainty_policy.dart`, added env-backed `uncertainty_*` settings in `backend/app/config/settings.py`, shared fixtures (`backend/tests/fixtures/uncertainty_policy_cases.json`), and cross-language unit tests.

## [Unreleased] — SP02 (T023, #36)

### Added
- Vision-model classifier router strategy (T023): implemented `VisionClassifierStrategy`, `VlmRouterConfig`, `calibrate_confidence`, and `register_vlm_strategy` in `backend/app/services/vlm_router.py` backed by `GeminiClient` (T016) with `Draft202012` JSON `response_schema`, env-backed `vlm_router_*` settings in `backend/app/config/settings.py`, recorded fixtures (`backend/tests/fixtures/vlm_router_cases.json`), and unit tests (`backend/tests/test_vlm_router.py`).

## [Unreleased] — SP02 (T022, #35)

### Added
- Deterministic pre-filter router strategy (T022): implemented `DeterministicPrefilterRouter`, `PrefilterConfig`, and `BaseRouterStrategy` / `RouterStrategyRegistry` in `app/lib/features/router/` wrapping `BarcodeDecoderService` (T011) and `OnDeviceOCRService` (T017), plus `DeterministicPrefilterStrategy` in `backend/app/services/prefilter_router.py`, env-backed pre-filter settings in `backend/app/config/settings.py`, shared fixtures (`backend/tests/fixtures/prefilter_router_cases.json`), and unit tests.

## [Unreleased] — SP02 (T019.1, #141)

### Added
- Live camera hardware integration, EXIF orientation correction, and 1080p JPEG image compression (T019.1): added `camera` and `image` packages, declared `android.permission.CAMERA` in AndroidManifest.xml, built `ImageProcessor` for EXIF rotation normalization and max 1920x1080 JPEG 85% compression, updated `CameraPreviewStage` for live camera feed, and added unit/widget tests.
## [Unreleased] — SP02 (T020.3, #142)

### Added
- Wired Supabase auth sign-in/sign-up, token refresh, sign-out, and `flutter_secure_storage` session persistence [#142].

## [0.2.0] — 2026-12-07 (SP01: Walking Skeleton, tag `v1`)

### Release Summary
- Promotes completed Sprint 01 (`T007`–`T021`) from `develop` to `main` (#136), including the Sprint 01 documentation closeout (#135).
- **Contracts & Backend:** `RouterOutput` v1 (`T007`), `Pipeline` interface & `PipelineRegistry` (`T014`), Supabase Auth/RLS/storage (`T015`), stateless FastAPI proxy & Gemini client (`T016`).
- **ML & Evaluation:** Label schema & Label Studio setup (`T008`), offline evaluation harness (`T009`), Batch 1 50-image dataset manifest & prep script (`T010`).
- **Mobile & Product Data:** Barcode decoding/checksum validation (`T011`), Open Food Facts & Open Library clients (`T012`), encrypted SQLCipher local DB (`T013`), on-device OCR baseline (`T017`), Material 3 design system (`T018`), camera capture screen (`T019`), 5-domain mock result & auth screens (`T020`), and grounded chat shell (`T021`).

### SP01 (T010, branch `23-t010-dataset-batch-1-first-50-images`)

### Added
- Batch 1 image preparation and Label Studio task export script (`ml/scripts/prepare_batch1.py`)
  with EXIF/GPS stripping, orientation correction, deterministic shuffling, and provenance
  validation, plus unit tests (`ml/tests/test_prepare_batch1.py`).
- Batch 1 provenance table (`ml/datasets/batch1_provenance.csv`), Label Studio import tasks
  (`ml/datasets/batch1_tasks.json`), Annotator 1 export (`ml/datasets/batch1_annotator1.json`),
  and validated evaluation manifest (`ml/datasets/eval_manifest.json`, 50 records).
- Added `pillow` and `types-Pillow` to `ml/requirements.txt` for image processing and CI type
  checking.

### SP01 (T021, #34)

### Added
- Chat shell with mock responses (T021): implemented grounded conversation interface shell in `app/lib/features/chat/` with Figma-faithful user/assistant speech bubbles, result context header card, suggested question pills (`Allergens?`, `Compare`), Riverpod state management (`chatProvider`), and widget tests.

### SP01 (T020.2, #127)

### Added
- Added mock auth, validated Login/Register screens, loading/errors, routing, and focused tests [#127].

### SP01 (T020.1, #126)

### Added
- Implemented 5-domain mock result layouts (`ProductResultCard`, `TextResultCard`,
  `EquationResultCard`, `FoodResultCard`, `FloraFaunaResultCard`), `ResultTopBar`,
  `BottomChatBar`, `ResultScreen` with responsive tablet width constraint, mock domain data
  (`app/lib/features/result/domain/mock_result_data.dart`), and phone/tablet widget tests
  (`app/test/features/result/result_screen_test.dart`) [#126].

### SP01 (T007, branch `20-t007-router-output-contract-v1`)

### Added
- Finalized `RouterOutput` v1 contract (`RouterStrategy`, `RouterCandidate`, `RouterOutput` with
  duplicate-domain rejection, `selected_domains`, `model_version`, `latency_ms`) in
  `backend/app/schemas/contracts.py` and `app/lib/domain/pipeline/contracts.dart` [SRS IR-40].
- Added `BaseRouterStrategy` and `RouterStrategyRegistry` in `backend/app/services/router.py`.
- Added cross-language recorded JSON fixtures (`backend/tests/fixtures/router_output_v1.json`) and
  contract tests in `backend/tests/test_router_contract_v1.py` and
  `app/test/domain/pipeline/router_contract_test.dart`.
- Documented `RouterOutput` v1 in `docs/specifications/interface-contracts.md` and `docs/api.md`,
  and added `docs/learning/T007_Study_Note.md`.

### SP01 (T015, branch Task/T015-supabase-setup)

### Added
- Supabase Auth profile synchronization and RLS-protected profiles, consent records, and
  consent-gated training contribution metadata [HLD §4.5, §7.2-7.5; SRS DR-07/08, FR-106..112].
- Private `training-images` bucket with per-user folder isolation and JPEG/PNG/WebP, 10 MiB
  upload constraints.
- Backend Supabase environment settings, Pydantic contracts for profiles, consent, and
  contributions, plus migration/configuration tests.

### SP01 (T009, branch `22-t009-evaluation-harness-accuracy-confusion-matrix-latency`)

### Added
- Offline evaluation harness (`ml/evaluation/`) comparing `vision_classifier`,
  `deterministic_prefilter`, and `manual_baseline` against `DatasetManifest` [SRS FR-113–118]:
  - Pydantic v2 evaluation contracts and pluggable `EvalStrategy` / `FixtureStrategy`
    (`ml/evaluation/schemas.py`, `ml/evaluation/strategy.py`).
  - Pure-Python exact-match accuracy, macro/micro F1, per-domain precision/recall/F1, 6×6
    confusion matrix, ECE calibration, fallback/handwritten-negative slice metrics, p50/p95
    latency, and mean/total cost (`ml/evaluation/metrics.py`).
  - Confidence threshold sweep and prompt-vs-auto crossover analysis (`ml/evaluation/thresholds.py`),
    multi-strategy Markdown/JSON comparator (`ml/evaluation/comparator.py`), and CLI runner
    (`ml/evaluation/runner.py`).
  - Unit test suite (`ml/tests/test_eval_*.py`) and `T009_Study_Note.md`.

### Changed
- Updated `.github/workflows/ci.yml` `ml` job to typecheck and enforce ≥80% coverage on both
  `labelling` and `evaluation`.

### SP01 (T008, branch `21-t008-label-schema-and-labelling-tool-setup`)

### Added
- Canonical dataset label schema (`ml/labelling/schema.py`) aligned with `RecognitionDomain` and
  SRS DR-12 (`AnnotatorSubmission`, `DatasetRecord`, `DatasetManifest`).
- Local Label Studio configuration (`ml/labelling/label_studio_config.xml`), Docker Compose setup
  (`ml/labelling/docker-compose.yml`), and annotation guide (`ml/labelling/README.md`).
- Label Studio JSON export converter (`ml/labelling/converter.py`) and inter-annotator agreement
  calculator (`ml/labelling/agreement.py`: exact-match rate, per-domain Cohen's κ, multi-label
  Krippendorff's α with Jaccard distance).
- Unit test suite (`ml/tests/`) and `ml` CI job in `.github/workflows/ci.yml`.

### Changed
- Agreed and completed all 6 labelling protocol decisions (tie-break rules, quality criteria,
  general-fallback/handwriting handling, Krippendorff's α ≥ 0.75 gate, Label Studio export format,
  provenance/consent fields) in `docs/specifications/labelling-protocol.md` (Feasibility Gate 3).

## [0.1.0] — 2026-11-21 (documentation scaffold, branch `docs/setup-project-docs`)

### Added
- Repository scaffold per project-structure.md: `app/`, `backend/`, `ml/`, `scripts/`, `.github/`
  (PR template, issue templates, CODEOWNERS owners-TBD, workflows placeholder) with placeholders
  for code files arriving in T006/T016.
- Root guides: `AGENTS.md` (copied from the team's Agent.md), `CLAUDE.md` (one line), `README.md`,
  `CONTRIBUTING.md`.
- Documentation set: `docs/` index, product, design, ml, api, security, testing (traceability),
  decisions (ADR-01…12), risks (R1…17), task board, changelog, setup, glossary, git-workflow.
- Specifications imported to `docs/specifications/`: SRS v1.0, HLD v1.0, AI/ML Design v1.0 (PDF),
  plus labelling-protocol and interface-contracts stubs.
- Project management: sprint plan v1.1 moved to `docs/project-management/` (image links adjusted to
  the new location), sprint files `sprint-00…07`, backlog format, retro and meeting templates.
- Sprint task-dependency diagrams SP00–SP07 in `docs/diagrams/` (SVG, per the diagram-design skill)
  plus PNG copies at 2x resolution (rasterized via headless Edge; SVGs remain the editable source).

### Changed
- Documentation header convention (team decision, 2026-11-21): documents open directly with their
  title — no YAML frontmatter and no metadata tables in any document. Ownership, status and version
  are tracked centrally in docs/README.md instead.

### Changed
- Sprint calendar revised to 14-day sprints (SP00 ends 23 Nov 2026; SP06 feature freeze moved to
  15 Feb 2027; the separate buffer row is merged into SP07, which now runs to the 28 Feb 2027
  completion target) — updated in the sprint plan and sprint files.
- docs/task.md restructured to the full task-plan board: Status (Blocked / Ready / Review / Done),
  Sprint, Days and Primary-area columns per NexLens_Task_Plan.md.

### Added
- Overall task-dependency diagram `docs/diagrams/tasks-overall.svg` / `.png`: all 95 tasks as
  ID-only circles grouped by dashed sprint boundaries, coloured by owner, all 176 dependencies
  drawn; embedded in docs/task.md.

### Added
- `.gitignore`: secrets and env files (`.env*` except the `.env.example` template, keystores),
  Flutter/Dart and Android/iOS build artefacts, Python backend caches, ML datasets and model
  weights (manifests stay, per project-structure.md §3), coverage output and editor/OS junk.

### Added
- Interactive task map `docs/task.html`: renders the task board as sprint columns with dependency
  edges, owner/status filters, search, upstream/downstream chain highlighting and pan/zoom. Reads
  its data live from docs/task.md (embedded snapshot as file:// fallback).

### Changed
- Task map (task.html) progress rendering: `Done` tasks show a green check and their outgoing
  dependency edges turn green; same-sprint dependency edges whose source is not complete turn red
  while that sprint is Active only — finished and upcoming sprints keep plain edges; the active sprint column is subtly highlighted with an
  Active / Completed / Upcoming badge computed from the fixed sprint dates.
- Board vocabulary gains `In Progress` (orange dot) between Ready and Review — a member may hold
  several ready tasks but executes one at a time; task.html filter and dot updated accordingly
  (Ready dot is now yellow).

### Added
- docs/task.html: viewer guide panel (the `?` button, top right) explaining every dot, arrow and
  sprint badge; automatic sprint-activation refresh (states recompute on their scheduled dates);
  a "What to do" summary per task in the inspector drawer; and an author-only progress editor
  that writes status changes back to docs/task.md and refreshes the map.

### Added
- GitHub Actions deployment for the task map (`.github/workflows/deploy-taskmap.yml`): publishes
  **only** `task.html` plus a root redirect to Pages on changes to `develop`. Replaces the earlier
  branch-based deployment, which published the whole docs/ folder.

### Fixed
- Pages artifact now excludes `task.md` and validates its exact file count. The task map falls back
  to its embedded snapshot when `task.md` is not deployed; Pages must use the GitHub Actions source
  because branch-based publishing is a repository setting and still exposes the full `docs/` tree.

### Changed
- Member placeholders replaced with real names across the board, sprint plan, sprint files, task
  map and the overall-diagram legend: A → Dasun, B → Pawani, C → Varminsiva, D → Isira.

### Added
- CI pipeline (T002): `.github/workflows/ci.yml` runs on every PR into develop/main and on pushes
  to protected branches — secret scan (gitleaks), dependency review, and path-gated Flutter
  (format, analyze, tests, coverage gate >= 80%) and backend (black, ruff, mypy, pytest) jobs that
  self-activate as app/backend code lands (T006/T016).

### Changed
- Board: T001 (Repository setup and branch protection) and T002 (CI pipeline) marked Done;
  snapshot date 2026-11-23.

### Changed
- Task IDs renumbered sequentially without gaps (T001–T095) per the updated task plan and sprint
  plan; the removed-gap IDs shifted down (T004→T003, T005→T004, T006→T005, T007→T006,
  T009→T007 … T104→T095). Updated: docs/task.md, sprint plan, sprint files, docs/task.html
  (fallback + What-to-do keys), CI workflow comments, cross-references in product/design/ml/api/
  security/setup docs, and all dependency diagrams (SVG + PNG regenerated).

### Unreleased (code)
- Application, backend and ML code: Flutter scaffold implemented in T006, backend proxy in T016 (SP01) [Sprint Plan §3].
- Product API smoke check (T003): implemented opt-in live reachability checks and mocked offline test suites for Open Food Facts and Open Library, verifying response parsing and rate-limit header extraction.
- Product API licensing terms (T003): documented fair-use rate limits and licensing terms (ODbL, DBCL, CC BY-SA) in `docs/references/product-api-terms.md`, with operational smoke report recorded in `docs/operations/product-api-smoke-2026-11-23.json`.
- Platform API smoke tests (T004): implemented environment-driven smoke checks for Pl@ntNet, Gemini, Supabase, and backend hosting in `scripts/platform_api_smoke.py`, with offline mock test suite in `backend/tests/test_platform_api_smoke.py` and diagnostic operations report recorded in `docs/operations/platform-api-smoke-2026-11-24.json`.
- Result schema and pipeline interface draft (T005): implemented Pydantic v2 schemas for ContextEnvelope, PipelineInput, UnifiedResult (RecognitionResult), RouterOutput, and Conversation contracts in `backend/app/schemas/contracts.py`; defined BasePipeline ABC and PipelineRegistry in `backend/app/services/pipeline.py` with comprehensive unit tests in `backend/tests/test_contract_draft.py`.
- Mobile client scaffold (T006): initialized Flutter application shell under `app/` targeting Android (`com.cyclops.nexlens`), configured Riverpod (`^3.5.0`) state management and `flutter_lints` rules, and added baseline widget tests with 100% core shell coverage.
- Setup guide (T006): documented Flutter SDK 3.47.x (Dart `>=3.13.0 <4.0.0`) requirements and app build/run/test commands in `docs/setup.md`.
- Design system and Flutter theme (T018): implemented Material 3 ThemeData (light and dark mode) with domain color tokens, typography scale, spacing tokens, responsive breakpoints for Phone (<600dp) and Tablet (>=600dp) viewports, core reusable widgets (`AppButton`, `AppCard`, `DomainChip`, `AppTextField`, `LoadingIndicator`, `ResponsiveLayout`), and comprehensive widget tests.
- Camera capture screen (T019): implemented camera capture screen rough UI with corner bracket framing box, mode selector pills (`Single`, `Multi`, `Video`, `Scan`), gallery button, shutter ring, switch camera control, and widget tests.
- Encrypted local database schema (T013): implemented SQLite + Drift ORM database schema with SQLCipher AES-256 encryption and Android KeyStore key binding, supporting Captures, RecognitionResults, ConversationMessages, ApiCaches, UserProfiles, CostLogs, and ConsentRecords tables.
- Responsive UI foundation: extended `AppBreakpoints` / `ResponsiveLayout` for width-first compact vs expanded layouts; adapted Splash and Capture for phone/tablet × portrait/landscape; documented conventions in `docs/screens/responsive-ui.md`.

### SP01 (T011, branch `Task/T011-barcode-decode`)

### Added
- Google ML Kit barcode scanning integration for on-device barcode decoding.
- Barcode decoder wrapper converting ML Kit barcode results into application-level `BarcodeResult`.
- Checksum validation support for EAN-13, UPC-A, ISBN-13, and ISBN-10 barcodes.
- Unit tests covering barcode checksum validation logic.

### SP01 (T014, branch `Task/T014-pipeline-interface`)

### Added
- Finalized v1 pipeline contracts (`PipelineInput`, `ContextEnvelope`, `UnifiedResult`, `SourceAttribution`) and domain/name `PipelineRegistry` with capability and health metadata in `backend/app/schemas/contracts.py` and `backend/app/services/pipeline.py` [SRS IR-39].
- Matching Dart client-side pipeline contracts, `Pipeline` interface, and `PipelineRegistry` in `app/lib/domain/pipeline/`.
- Parity and registry unit test suites in `backend/tests/test_pipeline_registry.py` and `app/test/domain/pipeline/pipeline_registry_test.dart`, plus study note in `docs/learning/T014_Study_Note.md`.

### SP01 (T016, branch `Task/T016-api-proxy`)

### Added
- Environment-backed `ProxySettings`, strict proxy request/response contracts, authenticated
  health and Gemini endpoints, per-user sliding-window rate limiting, and a stateless async
  Gemini client with bounded transient retries and response-schema validation [HLD §6.4, §7.3,
  §7.6; SRS IR-34, IR-47].
- Offline unit and endpoint tests for settings, Supabase bearer verification, rate limiting,
  Gemini request/response handling, retries, and error responses.

### SP01 (T012, branch `25-t012-open-food-facts-and-open-library-clients-with-fixtures`)

### Added
- Implemented Open Food Facts API client for packaged food product lookup.
- Implemented Open Library API client for ISBN-based book lookup.
- Added recorded API response fixtures for offline testing.
- Added offline unit tests for product lookup clients using fake HTTP responses.

### SP01 (T017, branch `30-t017-on-device-ocr-baseline-for-the-text-lane`)

### Added
- Added Google ML Kit based on-device OCR service for extracting printed text from images.
- Added OCR result model to store extracted text, blocks, and lines.
- Added offline unit tests for OCR recognition flow, empty results, invalid image handling, and OCR failures.

