# NexLens Evaluation Harness

Offline evaluation tool comparing domain-routing strategies (`vision_classifier`,
`deterministic_prefilter`, `manual_baseline`) against a canonical `DatasetManifest`
[SRS FR-113–118; AI/ML §9; HLD §8.5].

## Metrics Computed

- **Classification**: Exact-match accuracy, Macro-F1, Micro-F1, and per-domain Precision / Recall / F1 / Support across the 5 canonical `DomainLabel` classes.
- **Confusion Matrix**: 6×6 matrix over the 5 domains plus `unresolved` (projects multi-label records to top-1 ground truth and top-1 predicted candidate; full multi-label scoring is reported in per-domain Precision / Recall / F1).
- **Calibration**: 10-bin Expected Calibration Error (ECE).
- **Fallback & Negative Slices**:
  - `fallback_accuracy`: rate at which `is_general_fallback=True` images return `unresolved=True` or empty predictions.
  - `handwritten_negative_rejection_rate`: rate at which `is_handwritten_negative=True` images are rejected/unresolved.
  - Unlabelable images (`is_labelable=False`) are excluded from scoring and counted in `excluded_unlabelable`.
- **Latency & Cost**: `mean_ms`, `p50_ms`, `p95_ms`, `min_ms`, `max_ms`, and `total_usd` / `mean_usd`.
- **Threshold Sweep**: Accuracy, coverage, macro-F1, and unresolved rate across confidence thresholds (`0.10`–`0.90`), plus prompt-vs-auto `recommended_threshold` (comparing against `manual_baseline` when provided).

## CLI Usage

```bash
cd ml
python -m evaluation.runner \
  --manifest datasets/eval_manifest.json \
  --predictions fixtures/vision.json fixtures/prefilter.json fixtures/manual.json \
  --output ../docs/evidence/eval_report.json \
  --markdown ../docs/evidence/eval_report.md
```
