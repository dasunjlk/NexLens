---
title: T007 Router Output Contract v1 — Study Note
task_id: T007
sprint: SP01
branch: 20-t007-router-output-contract-v1
owner: Dasun
status: review
version: 1.0
last_updated: 2026-11-30
related_docs: [../design.md, ../api.md, ../ml.md, ../specifications/interface-contracts.md]
requirements: [SRS IR-40, SRS FR-27, SRS FR-28, SRS FR-29, SRS FR-30, SRS FR-31, SRS NFR-61]
interfaces: [I1, I2, I3, I5, I6]
---

# T007 Router Output Contract v1

## 1. Purpose
- Finalizes the shared router output contract (`RouterOutput` v1, `RouterCandidate`, `RouterStrategy`) and strategy interface (`BaseRouterStrategy`, `RouterStrategyRegistry`) across the FastAPI backend and Flutter/Dart client. [Doc] (docs/task.md; docs/specifications/interface-contracts.md)
- Unblocks **T022 (Deterministic pre-filter router strategy)** and **T023 (Vision-model classifier router strategy)**, and aligns with **T014 (Pipeline interface)**. [Doc] (docs/task.md)
- Linked requirements: **SRS IR-40**, **FR-27–31**, **NFR-61**, and **HLD §3.6**. [Doc]

## 2. Scope
- In scope:
  - Extending `RouterCandidate` and `RouterOutput` in `backend/app/schemas/contracts.py` with `RouterStrategy`, `selected_domains`, duplicate-domain rejection, `rationale`, `model_version`, and `latency_ms`. [Doc]
  - Adding `BaseRouterStrategy` and `RouterStrategyRegistry` in `backend/app/services/router.py`. [Doc]
  - Adding full Dart parity (`RouterStrategy`, `RouterCandidate`, `RouterOutput`) in `app/lib/domain/pipeline/contracts.dart`. [Doc]
  - Cross-language recorded JSON fixtures (`backend/tests/fixtures/router_output_v1.json`) and unit tests in both `backend/tests/test_router_contract_v1.py` and `app/test/domain/pipeline/router_contract_test.dart`. [Doc]
  - Updating `docs/specifications/interface-contracts.md`, `docs/api.md`, and `docs/changelog.md`. [Doc]
- Explicitly out of scope:
  - Implementing the deterministic pre-filter (T022), VLM classifier (T023), or threshold tuning (T024). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Ranked candidates without duplicates**: `RouterOutput` rejects duplicate `RecognitionDomain` entries and sorts `candidates` descending by `confidence` (tie-breaking by domain wire value). [Doc] (backend/app/schemas/contracts.py; app/lib/domain/pipeline/contracts.dart)
- **Threshold & uncertainty path**: If `candidates` is empty or `candidates[0].confidence < threshold`, `unresolved` becomes `true` and `selected_domains` is forced to `[]`, enabling `general_description_fallback` (never a sixth domain). [Doc] (SRS IR-40; docs/design.md §5.3)
- **Multi-label dispatch (`selected_domains`)**: When resolved, all candidates with `confidence >= threshold` populate `selected_domains` so multiple pipelines can run in parallel [SRS FR-30 [E]]. [Doc]

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `PipelineInput` | Pydantic / Dart model | Image or crops + context | Passed into `BaseRouterStrategy.route()`. [Doc] |
| In | `threshold` | `float` / `double` | `[0.0, 1.0]` (default `0.5`) | Configurable cutoff [SRS FR-28]. [Doc] |
| Out | `RouterOutput` | Pydantic / Dart JSON | Ranked candidates + `selected_domains` | `unresolved=True` below threshold [SRS IR-40]. [Doc] |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| A: Extend `contracts.py` + `contracts.dart` + shared JSON fixtures | Single source of truth across Python and Dart; tested by both CI jobs | Requires keeping both files in sync | Zero new deps | **ADD** [Doc] |
| B: Code-gen from OpenAPI / JSON Schema | Automatic sync | Adds build toolchain complexity not in stack | Tooling overhead | **DEFER** [Inferred] |

## 6. Decision
- **Chosen approach:** MODIFY `contracts.py` and `contracts.dart` with shared `router_output_v1.json` fixture tests, and ADD `BaseRouterStrategy` / `RouterStrategyRegistry` in `backend/app/services/router.py`. [Doc]
- **Reason:** Matches T014's cross-language contract pattern and satisfies HLD §8.4 / SRS NFR-61 fixture-based contract testing. [Doc]
- **ADR:** Implements [ADR-05](../decisions.md#adr-05-deterministic-pre-filter-and-an-explicit-uncertainty-path-in-the-router). [Doc]

## 7. Implementation Notes
- Backend: `backend/app/schemas/contracts.py`, `backend/app/services/router.py`. [Doc]
- Client: `app/lib/domain/pipeline/contracts.dart`. [Doc]
- Fixtures & tests: `backend/tests/fixtures/router_output_v1.json`, `backend/tests/test_router_contract_v1.py`, `app/test/domain/pipeline/router_contract_test.dart`. [Doc]

## 8. Limits and Risks
- `BaseRouterStrategy.route()` is synchronous like `BasePipeline.recognize()`; async cloud strategies in T023/T031 can wrap or adapt as needed. [Inferred]
- Confidence values are schema-bounded to `[0.0, 1.0]`; actual temperature-scaling calibration happens during T023/T036. [Doc] (docs/ml.md §1)

## 9. Verification and Evidence
- `ruff check` & `ruff format --check` on T007 backend files: passed. [Test]
- `dart format` & `dart analyze` on `contracts.dart` and `router_contract_test.dart`: passed (`No issues found!`). [Test]
- `flutter test test/domain/pipeline/router_contract_test.dart`: **4/4 tests passed**. [Test]
- Full backend `pytest --cov=app` (with `pydantic-settings` installed) and `flutter test --coverage` (`>= 80%` gate) run in GitHub Actions CI on the PR. [Inferred]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | yes (IR-40) | Documented `RouterOutput` v1 field table and confidence convention in `docs/specifications/interface-contracts.md` and `docs/api.md`. [Doc] |
| `docs/changelog.md` | yes | Logged T007 under `[Unreleased]`. [Doc] |

## 11. Sources
1. Team Cyclops, `docs/specifications/interface-contracts.md` (SRS IR-40) and `docs/design.md` (§5.3). [Doc]
2. Team Cyclops, `backend/app/schemas/contracts.py` and `app/lib/domain/pipeline/contracts.dart`. [Doc]
3. Local `ruff`, `dart analyze`, and `flutter test` runs (2026-11-30). [Test]

## 12. Open Questions
- Confirm exact confidence threshold default per strategy during T024 (`Uncertainty policy`). [Doc]
