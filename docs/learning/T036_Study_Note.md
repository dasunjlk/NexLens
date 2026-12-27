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
- **`vision_classifier` (`vlm-gemini-3-flash-preview`, `maxOutputTokens=2048`):** First **21** images (`b1_0001`–`b1_0021`) completed with **0** `JSONDecodeError`s; the remaining **29** (`b1_0022`–`b1_0050`) hit `HTTP 429: Too Many Requests` (free-tier daily RPD quota). Recorded metrics across all 50: Exact Acc `0.4200` (21/50), Macro-F1 `0.5762`, Micro-F1 `0.5833`, ECE `0.0040`, Unresolved `0.5800` (the 29 rate-limited items), p50 `45979.22 ms`, p95 `55666.08 ms`, Mean Cost `\$0.000083`. [Test] (docs/evidence/router_eval_run1.md)
- **`manual_baseline` (`manual-baseline-v1`):** Exact Acc `1.0000`, p50/p95 `1500.00 ms`, Mean Cost `\$0.000000`. [Test]
- **`deterministic_prefilter` (T022):** Deferred — on-device ML Kit barcode/OCR signals for `b1_0001`–`b1_0050` are not yet exported from the Flutter app; will be evaluated via `--prefilter-signals` in a follow-up run. [Doc]

## 4. Verification and Evidence
- `cd ml && ruff check . && black --check .`: passed. [Test]
- `cd ml && pytest`: **39/39 tests passed** (CI enforces `--cov=labelling --cov=evaluation --cov-fail-under=80` in `.github/workflows/ci.yml`). [Test]
- Evidence: `docs/evidence/router_eval_run1.json`, `docs/evidence/router_eval_run1.md`, `docs/evidence/predictions_run1/`. [Test]
