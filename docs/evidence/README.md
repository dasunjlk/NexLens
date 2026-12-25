# Evidence

Evaluation results, test reports and demo captures that back the claims made in the docs.

## What goes in here

- Evaluation-harness outputs: accuracy, per-domain confusion matrices, latency and cost per
  strategy, threshold analysis [SRS FR-113–115; HLD §8.5].
- Test reports per sprint (coverage gate results, device-matrix runs) [SRS §6.6].
- Usability session records (SUS scores, task success) [SRS NFR-44].
- Labelled-dataset manifests and inter-annotator agreement reports [SRS DR-12; AI/ML §6.3].
- Demo captures/screenshots — **never real user data** [HLD §8.1; AGENTS.md].

## Current state

- **T036 — Router Baseline Evaluation Run 1 (`eval_manifest.json`, 50 Batch 1 images):**
  - [router_eval_run1.md](router_eval_run1.md) — Markdown summary (accuracy, macro/micro F1, ECE, 6×6 confusion matrix, p50/p95 latency, cost, threshold sweep).
  - [router_eval_run1.json](router_eval_run1.json) — Machine-readable `StrategyComparisonReport`.
  - `predictions_run1/` — Recorded `PredictionSet` snapshots (`vision_classifier.json`, `manual_baseline.json`) for offline reproducibility.
