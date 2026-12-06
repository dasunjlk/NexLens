---
title: Dataset Batch 1 (First 50 Images) — Study Note
task_id: T010
sprint: SP01
branch: 23-t010-dataset-batch-1-first-50-images
owner: Dasun
status: review
version: 0.1
last_updated: 2026-12-06
related_docs: [../ml.md, ../specifications/labelling-protocol.md, ../task.md]
requirements: [DR-12, FR-118]
interfaces: [none]
---

# Dataset Batch 1 (First 50 Images)

## 1. Purpose
- Curates and labels the first 50-image evaluation batch (`b1_0001`–`b1_0050`) so the evaluation harness (T009) can run against real multi-domain and ambiguous examples [Doc: `docs/task.md`].
- Strips EXIF/GPS metadata and normalizes orientation before annotation so no personal device metadata is retained [Doc: `AGENTS.md`].

## 2. Scope
- In scope: Collecting 50 English, printed/real-world images across the 5 canonical domains (`text`, `packaged_product`, `prepared_food`, `flora_fauna`, `equation`) plus ambiguous multi-label cases, provenance tracking, and Annotator 1 labelling in Label Studio.
- Out of scope: Second-annotator labelling and Krippendorff's α adjudication (scheduled in T025), raw image commits (excluded via `.gitignore`).

## 3. Concepts and How It Works
- `ml/scripts/prepare_batch1.py` scans source folders, strips EXIF/GPS, applies `ImageOps.exif_transpose`, shuffles with `seed=42` to avoid domain clustering during annotation, and writes `ml/datasets/batch1_provenance.csv` [Test].
- `--export-tasks` validates `image_source`, `source_detail`, `licence`, and `consent_verified` and outputs `ml/datasets/batch1_tasks.json` for Label Studio [Test].
- `ml/labelling/converter.py` converts the Label Studio export into `ml/datasets/eval_manifest.json` validated against `DatasetManifest` (`50` records) [Test].
