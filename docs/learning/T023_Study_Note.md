---
title: T023 Vision-Model Classifier Router Strategy — Study Note
task_id: T023
sprint: SP02
branch: 36-t023-vision-model-classifier-router-strategy
owner: Dasun
status: review
version: 1.0
last_updated: 2026-12-10
related_docs: [../design.md, ../ml.md, ../api.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-25, SRS FR-27, SRS FR-28, SRS FR-29, SRS FR-30, SRS FR-31, SRS IR-40]
interfaces: [I1]
---

# T023 Vision-Model Classifier Router Strategy

## 1. Purpose
- Implements the `vision_classifier` domain-routing strategy (`BaseRouterStrategy` from T007) using `GeminiClient` (T016) with structured JSON output (`Draft202012` `response_schema`) and temperature-scaled confidence calibration. [Doc] (docs/ml.md §1, §6; docs/specifications/interface-contracts.md)
- Serves as the cloud vision-language classifier for unresolved captures and for the strategy comparison benchmark (T036). [Doc] (docs/ml.md §2)
- Linked requirements: **SRS FR-25**, **FR-27–31**, **IR-40**. [Doc]

## 2. Scope
- In scope:
  - Env-backed `vlm_router_*` configuration in `backend/app/config/settings.py`. [Doc]
  - `VlmRouterConfig`, `VisionClassifierStrategy`, `calibrate_confidence`, and `register_vlm_strategy` in `backend/app/services/vlm_router.py`. [Doc]
  - Recorded fixtures (`backend/tests/fixtures/vlm_router_cases.json`) and unit tests (`backend/tests/test_vlm_router.py`). [Doc]
- Explicitly out of scope:
  - Confidence threshold tuning and ask-user fallback policy (T024), `/recognize` endpoint wiring (T031), and on-device LiteRT classifier training/quantization (T038/T049). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Structured JSON classification**: Sends `VLM_CLASSIFICATION_SCHEMA` (`Draft202012`) to `GeminiClient.generate()` constraining `domain` to the five `RecognitionDomain` values and `confidence` to `[0.0, 1.0]`. [Doc]
- **Temperature scaling (`calibrate_confidence`)**: When `calibration_temperature != 1.0`, applies logit temperature scaling (`sigmoid(logit(p) / T)`) with `[1e-6, 1 - 1e-6]` clamping. [Doc] (docs/ml.md §1)
- **Sync + Async bridge**: Exposes `async def route_async(...)` for FastAPI callers (T031) and implements `BaseRouterStrategy.route(...)` synchronously using `asyncio.run` (or a `ThreadPoolExecutor` when an event loop is active). [Doc]
- **Fail-soft upstream handling**: With `fail_soft_on_error=True` (default), `GeminiClientError` or malformed `parsed_json` yields an `unresolved=True` `RouterOutput` (`candidates=[]`, `general_description_fallback=True`) per `docs/api.md §3`. [Doc]

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `PipelineInput` | Pydantic model | Image base64/MIME in `context.metadata` or `text_context` | Passed to `route()` / `route_async()`. [Doc] |
| In | `threshold` | `float` | `[0.0, 1.0]` (default `0.5`) | Configurable cutoff [SRS FR-28]. [Doc] |
| Out | `RouterOutput` | `RouterOutput` v1 | Ranked candidates + `selected_domains` | `strategy = vision_classifier`, `latency_ms` recorded. [Doc] |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A: `GeminiClient` + `response_schema` + sync/async bridge | Reuses T016 retries/timeouts/error mapping; works with both `RouterStrategyRegistry` and FastAPI | Requires thread bridge if `route()` is called inside an active event loop | Cloud Gemini Flash API latency/cost | **ADD** [Doc] |
| B: Make `BaseRouterStrategy.route` async | Native async without bridge | Breaks T007/T022 sync contract | Contract churn | **DEFER** [Inferred] |

## 6. Decision
- **Chosen approach:** ADD `VisionClassifierStrategy` in `backend/app/services/vlm_router.py` wrapping `GeminiClient` with `route_async` + sync `route`. [Doc]
- **Reason:** Preserves `BaseRouterStrategy` contract (T007) while supporting async FastAPI execution (T031). [Doc]

## 7. Implementation Notes
- Config: `backend/app/config/settings.py` (`vlm_router_*`). [Doc]
- Implementation: `backend/app/services/vlm_router.py`. [Doc]
- Tests & fixtures: `backend/tests/test_vlm_router.py`, `backend/tests/fixtures/vlm_router_cases.json`. [Doc]

## 8. Limits and Risks
- Calibration temperature defaults to `1.0` until validation-set fitting in T024/T036. [Doc]
- Local `pytest` execution requires `pydantic-settings` and `httpx` (installed in CI). [Test]

## 9. Verification and Evidence
- `ruff check` & `ruff format --check` on `app/config/settings.py`, `app/services/vlm_router.py`, and `tests/test_vlm_router.py`: passed. [Test]
- `pytest tests/test_vlm_router.py`: pending CI (`pydantic-settings` not installed in local Python 3.11 environment). [Test]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | Uses existing `RouterOutput` v1 contract |
| `docs/task.md`, `docs/changelog.md` | yes | Updated T023 status to `Review` and logged T023 under `[Unreleased]`. [Doc] |

## 11. Sources
1. Team Cyclops, `docs/ml.md` (§1, §2, §6), `docs/api.md` (§1, §3), `docs/specifications/interface-contracts.md` (IR-40). [Doc]
2. Local `ruff check` and `ruff format --check` runs (2026-12-10). [Test]

## 12. Open Questions
- Fit `vlm_router_calibration_temperature` and tune `vlm_router_threshold` on the evaluation set in **T024** and **T036** (owner: AI Lead / Dasun). [Doc]
