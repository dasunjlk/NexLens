---
title: T022 Deterministic Pre-Filter Router Strategy — Study Note
task_id: T022
sprint: SP02
branch: 35-t022-deterministic-pre-filter-router-strategy
owner: Dasun
status: review
version: 1.0
last_updated: 2026-12-10
related_docs: [../design.md, ../ml.md, ../decisions.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-25, SRS FR-27, SRS FR-28, SRS FR-29, SRS FR-30, SRS FR-31, SRS IR-40]
interfaces: [I1]
---

# T022 Deterministic Pre-Filter Router Strategy

## 1. Purpose
- Implements the deterministic pre-filter routing strategy that runs on-device barcode decoding and OCR first to resolve clear `packaged_product`, `text`, and formula-like `equation` inputs without invoking a vision model. [Doc] (docs/decisions.md ADR-05; docs/ml.md §1)
- Sits between SS1 (on-device perception: T011 barcode decoder, T017 OCR) and SS4 (domain routing via `RouterOutput` v1 from T007). [Doc] (docs/design.md §2–§4)
- Linked requirements: **SRS FR-25**, **FR-27–31**, **IR-40**, and **ADR-05**. [Doc]

## 2. Scope
- In scope:
  - Dart `BaseRouterStrategy` / `RouterStrategyRegistry` parity (`app/lib/features/router/router_strategy.dart`), externalized `PrefilterConfig` (`prefilter_config.dart`), and `DeterministicPrefilterRouter` (`deterministic_prefilter_router.dart`). [Doc]
  - Backend `DeterministicPrefilterStrategy` (`backend/app/services/prefilter_router.py`) and env-backed `ProxySettings` fields (`backend/app/config/settings.py`). [Doc]
  - Shared fixture cases (`backend/tests/fixtures/prefilter_router_cases.json`) and unit tests in Flutter and Python. [Doc]
- Explicitly out of scope:
  - Vision-model classifier strategy (T023), confidence threshold tuning and ask-user fallback policy (T024), and `/recognize` endpoint wiring (T031). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Barcode checksum gate**: Validated EAN-13 / UPC-A barcodes (`isValid == true`) emit `packaged_product` at `validBarcodeConfidence` (`0.95`); unverified barcodes emit `0.35` (below the `0.5` default threshold) so invalid codes do not falsely lock the domain. [Doc] (app/lib/features/router/deterministic_prefilter_router.dart)
- **OCR text & equation heuristic**: Non-empty OCR text meeting `minTextChars` (`12`) or `minTextBlocks` (`1`) emits `text` (`0.85`). If strong math operators (`=`, `+`, `×`, `÷`, `√`, etc.) appear at or above `mathSymbolRatioThreshold` (`0.15`), `equation` (`0.70`) is emitted (and `text` is also emitted for longer mixed-content pages). [Doc]
- **Fail-soft & unresolved fallback**: Detector exceptions are caught per detector so one failure does not block the other; inputs with no clear signal return `candidates: []` (`unresolved: true`, `general_description_fallback: true`) for escalation to T023/T034. [Doc] (docs/design.md §5.3)

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `PipelineInput` | Dart / Pydantic model | Image path or SS1 metadata | On-device reads image path; backend reads `context.metadata` (`barcodes`, `ocr`). [Doc] |
| In | `threshold` | `double` / `float` | `[0.0, 1.0]` (default `0.5`) | Configurable cutoff [SRS FR-28]. [Doc] |
| Out | `RouterOutput` | `RouterOutput` v1 | Ranked candidates + `selected_domains` | `strategy = deterministic_prefilter`, `latency_ms` recorded. [Doc] |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A: Dual-side (Flutter on-device + Backend `BaseRouterStrategy` over I1 metadata) | Matches T011/T017 on-device location and T007 backend registry | Requires keeping scoring rules aligned via shared fixtures | Zero new deps; sub-ms scoring overhead | **ADD** [Doc] |
| B: Backend-only pre-filter | Single Python implementation | Would require shipping raw images or duplicating ML Kit on server | Violates edge-first ADR-01/ADR-05 | **REJECT** [Doc] |

## 6. Decision
- **Chosen approach:** ADD `DeterministicPrefilterRouter` in Flutter and `DeterministicPrefilterStrategy` in backend Python, backed by `PrefilterConfig` and shared JSON fixtures. [Doc]
- **Reason:** Keeps ML Kit barcode/OCR perception on-device (ADR-01, ADR-05) while fulfilling `BaseRouterStrategy` in `backend/app/services/router.py` for T031/T036. [Doc]
- **ADR:** Implements [ADR-05](../decisions.md#adr-05-deterministic-pre-filter-and-an-explicit-uncertainty-path-in-the-router). [Doc]

## 7. Implementation Notes
- Flutter: `app/lib/features/router/{router_strategy.dart,prefilter_config.dart,deterministic_prefilter_router.dart}`, tested in `app/test/features/router/deterministic_prefilter_router_test.dart`. [Doc]
- Backend: `backend/app/services/prefilter_router.py`, `backend/app/config/settings.py`, tested in `backend/tests/test_prefilter_router.py` with `backend/tests/fixtures/prefilter_router_cases.json`. [Doc]

## 8. Limits and Risks
- Heuristic thresholds (`minTextChars`, `mathSymbolRatioThreshold`) are initial defaults; empirical tuning against Batch 1/2 datasets happens in T024 and T036. [Doc]
- Backend `pytest` collection depends on `pydantic-settings` (installed in CI, not present in the local Python 3.11 environment). [Test]

## 9. Verification and Evidence
- `dart format lib/features/router test/features/router`: 4 files formatted (0 issues). [Test]
- `flutter analyze --no-pub --no-fatal-infos lib/features/router test/features/router`: `No issues found!`. [Test]
- `flutter test --no-pub test/features/router/deterministic_prefilter_router_test.dart`: **8/8 tests passed**. [Test]
- `ruff check` & `ruff format --check` on backend T022 files: passed. [Test]
- Backend `pytest`: blocked locally by missing `pydantic-settings` package; runs in CI. [Test]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no (uses existing `RouterOutput` v1 / I1 `context.metadata`) | — |
| `docs/task.md`, `docs/changelog.md` | yes | Updated T022 status to `Review` and logged T022 under `[Unreleased]`. [Doc] |

## 11. Sources
1. Team Cyclops, `docs/decisions.md` (ADR-05), `docs/ml.md` (§1), `docs/specifications/interface-contracts.md` (IR-40). [Doc]
2. Local `dart format`, `flutter analyze`, `flutter test`, and `ruff` runs (2026-12-10). [Test]

## 12. Open Questions
- Tune `PrefilterConfig` defaults against the labelled evaluation set in **T024** and **T036** (owner: AI Lead / Dasun). [Doc]
