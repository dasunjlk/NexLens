---
title: T009 Evaluation Harness — Study Note
task_id: T009
sprint: SP01
branch: 22-t009-evaluation-harness-accuracy-confusion-matrix-latency
owner: Dasun
status: review
version: 1.0
last_updated: 2026-11-26
related_docs: [../ml.md, ../testing.md, ../setup.md, ../changelog.md]
requirements: [SRS FR-113, SRS FR-114, SRS FR-115, SRS FR-116, SRS FR-118, AI/ML §5, AI/ML §9]
interfaces: [none]
---

# T009 Evaluation Harness

## 1. Purpose
- T009 builds the offline evaluation harness that benchmarks domain-routing strategies (`vision_classifier`, `deterministic_prefilter`, `manual_baseline`) on accuracy, per-domain confusion matrices, calibration (ECE), latency, and cost. [Doc] (docs/task.md; docs/ml.md §2, §7)
- It unblocks **T024 (Confidence threshold and ask-user fallback policy)** and **T036 (Router baseline evaluation run 1)**. [Doc] (docs/task.md; docs/project-management/NexLens_Sprint_Plan.md)
- Linked requirements: **SRS FR-113–116**, **HLD §8.5**, and **AI/ML §5 / §9**. [Doc]

## 2. Scope
- In scope:
  - Pydantic v2 prediction/report contracts and `EvalStrategy` / `FixtureStrategy` interface (`ml/evaluation/schemas.py`, `strategy.py`). [Doc]
  - Pure-Python metrics engine (`ml/evaluation/metrics.py`): exact-match accuracy, macro/micro F1, per-domain precision/recall/F1, 6×6 confusion matrix, 10-bin ECE, p50/p95 latency, cost stats, and fallback/handwritten-negative slice metrics. [Doc]
  - Threshold sweep (`ml/evaluation/thresholds.py`), multi-strategy Markdown/JSON comparator (`ml/evaluation/comparator.py`), and CLI runner (`ml/evaluation/runner.py`). [Doc]
  - Unit tests (`ml/tests/test_eval_*.py`) and CI integration (`.github/workflows/ci.yml`). [Doc]
- Explicitly out of scope:
  - Implementing the router strategies themselves (T022/T023) or running on the real 50/200-image benchmark (T010/T036). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Slice isolation**: `is_labelable=False` records are excluded from scoring (`excluded_unlabelable`); `is_general_fallback=True` records are scored separately (`fallback_accuracy`); `is_handwritten_negative=True` records track rejection rate. [Doc] (docs/specifications/labelling-protocol.md; ml/evaluation/metrics.py)
- **Expected Calibration Error (ECE)**: 10 equal-width confidence bins over `[0.0, 1.0]` comparing top-1 confidence against top-1 correctness (`<= 0.10` target in AI/ML §5). [Doc] (docs/ml.md §5; ml/evaluation/metrics.py)
- **Threshold sweep**: Re-evaluates `PredictionRecord.candidates` across `0.10..0.90`, computing `auto_accuracy`, `coverage`, `macro_f1`, and `unresolved_rate`, and finding the lowest threshold matching `manual_baseline` accuracy (or maximizing macro-F1). [Doc] (ml/evaluation/thresholds.py)

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `DatasetManifest` | JSON (`ml/labelling/schema.py`) | `eval` split | Ground truth + slice flags. [Doc] |
| In | `PredictionSet` | JSON (`ml/evaluation/schemas.py`) | 1+ per strategy | Strategy predictions, latency, cost. [Doc] |
| Out | `StrategyComparisonReport` | JSON + Markdown | 1+ `EvaluationReport`s | Saved via `--output` / `--markdown`. [Doc] |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| A: Pure-Python metrics + Pydantic v2 | Zero heavy native deps (`numpy`/`sklearn`), deterministic, fast CI | Manual math for percentiles/ECE/F1 | MIT (`pydantic`); \$0 | **ADD** [Doc] |
| B: `scikit-learn` + `numpy` | Built-in `f1_score` / `confusion_matrix` | Larger CI install and wheel footprint | BSD-3-Clause | **DEFER** [Inferred] |

## 6. Decision
- **Chosen approach:** ADD — Pure-Python evaluation harness with Pydantic v2 contracts and `FixtureStrategy` for offline CI runs (SRS FR-116). [Doc]
- **Reason:** Matches `ml/requirements.txt` (`pydantic>=2.0,<3.0`), keeps CI fast, and cleanly separates strategy execution from metric computation. [Doc]

## 7. Implementation Notes
- Dependencies: `pydantic>=2.0,<3.0` only. [Doc] (ml/requirements.txt)
- Key paths: `ml/evaluation/{schemas,strategy,metrics,thresholds,comparator,runner}.py`, `ml/tests/test_eval_{schemas,metrics,runner}.py`. [Doc]

## 8. Limits and Risks
- `compute_confusion_matrix` uses top-1 predicted domain vs primary ground-truth domain for the 6×6 view; multi-label performance is captured in `per_domain` binary counts, `macro_f1`, and `exact_match_accuracy`. [Doc] (ml/evaluation/metrics.py)
- Real baseline numbers remain pending until T010 (Dataset batch 1) and T022/T023 (Router strategies) land for T036. [Doc] (docs/task.md)

## 9. Verification and Evidence
- `ruff check ml`: passed (`All checks passed!`). [Test]
- `ruff format --check ml`: passed (`20 files already formatted`). [Test]
- `pytest ml/tests -v`: **30/30 tests passed** (18 labelling + 12 evaluation). [Test]
- Evidence files: N/A for T009 setup — first real evaluation run outputs land in `docs/evidence/` during T036 (`Router baseline evaluation run 1`). [Doc] (docs/evidence/README.md)

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | No interface contract changed. [Inferred] |
| `.github/workflows/ci.yml`, `docs/setup.md`, `docs/changelog.md` | yes | Added `evaluation` to `mypy` and `--cov=evaluation` in CI; documented in setup and changelog. [Doc] |

## 11. Sources
1. Team Cyclops, `docs/ml.md` (§2, §5, §7) and `docs/task.md` (T009, T024, T036). [Doc]
2. Team Cyclops, `docs/specifications/labelling-protocol.md` (§3–§4). [Doc]
3. Local `ruff` and `pytest` runs on `ml/tests/` (2026-11-26). [Test]

## 12. Open Questions
- Confirm default threshold sweep granularity (`0.10..0.90`) during T024 (`Uncertainty policy`). [Doc]
