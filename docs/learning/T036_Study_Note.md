---
title: T036 Router Baseline Evaluation Run 1 — Study Note
task_id: T036
sprint: SP03
branch: 49-t036-router-baseline-evaluation-run-1
owner: Dasun
status: review
version: 1.0
last_updated: 2026-12-25
related_docs: [../ml.md, ../testing.md, ../evidence/router_eval_run1.md]
requirements: [SRS FR-113, SRS FR-114, SRS FR-115, SRS FR-116, AI/ML §9]
interfaces: [none]
---

# T036 Router Baseline Evaluation Run 1

## 1. Purpose
- Connects the T009 offline evaluation harness (`ml/evaluation/`) to the T022/T023/T024 routing strategies and records the first baseline evaluation run in `docs/evidence/`. [Doc] (docs/ml.md §2; docs/evidence/README.md)

## 2. Scope
- In scope:
  - Self-contained `EvalStrategy` adapters (`ml/evaluation/adapters.py`) for `deterministic_prefilter`, `vision_classifier`, and `manual_baseline`. [Doc]
  - Baseline CLI runner (`ml/scripts/run_baseline_eval.py`) supporting live Gemini VLM classification, pre-extracted perception signals, and offline `PredictionSet` fixtures. [Doc]
  - Unit tests (`ml/tests/test_eval_adapters.py`, `ml/tests/test_run_baseline_eval.py`). [Doc]
  - Run 1 evidence on `ml/datasets/eval_manifest.json` (50 Batch 1 images). [Test]
- Explicitly out of scope:
  - Batch 2 (100 images, T025 still in `Review`) and on-device ML Kit signal export for `deterministic_prefilter` (pending device capture). [Doc]

## 3. Observed Baseline Results (Run 1, 50 Batch 1 Images)
- **`vision_classifier` (`vlm-gemini-3-flash-preview`):** Exact Acc `0.2600`, Macro-F1 `0.3937`, Micro-F1 `0.4054`, ECE `0.0171`, Unresolved `0.7200` (free-tier burst rate-limiting/503s), p50 `1996.46 ms`, p95 `7061.78 ms`, Mean Cost `\$0.000039`. On resolved items (28% coverage), `Auto Acc` is `0.9286` at threshold `0.50` and `1.0000` at `0.90`. [Test] (docs/evidence/router_eval_run1.md)
- **`manual_baseline` (`manual-baseline-v1`):** Exact Acc `1.0000`, p50/p95 `1500.00 ms`, Mean Cost `\$0.000000`. [Test]

## 4. Verification and Evidence
- `cd ml && ruff check . && black --check .`: passed. [Test]
- `cd ml && pytest`: **39/39 tests passed**. [Test]
- Evidence: `docs/evidence/router_eval_run1.json`, `docs/evidence/router_eval_run1.md`, `docs/evidence/predictions_run1/`. [Test]
