---
title: Label Studio Setup & Annotation Guide
owner: AI Lead
status: active
version: 1.0
last_updated: 2026-11-25
related: [../../docs/specifications/labelling-protocol.md, ../../docs/ml.md]
---

# Label Studio Setup & Annotation Guide

Local annotation setup for NexLens evaluation and fine-tuning datasets using
**Label Studio** [HLD §5.6; Labelling Protocol §6].

## 1. Prerequisites

- Docker & Docker Compose
- Python 3.12+ with `pip install -r ml/requirements.txt`

## 2. Start Label Studio Locally

```bash
docker compose -f ml/labelling/docker-compose.yml up -d
```

Open `http://localhost:8080` and create a local account. All data stays in
`ml/labelling/data/` (git-ignored) and raw images in `ml/datasets/` are mounted
read-only at `/label-studio/files`.

## 3. Configure the Project

1. Create a new project in Label Studio (e.g. `NexLens-Eval-Batch1`).
2. Go to **Settings → Labeling Interface → Code** and paste the contents of
   [label_studio_config.xml](label_studio_config.xml).
3. Import task JSON containing at minimum:
   - `image_url` (e.g. `/data/local-files/?d=raw/img_001.jpg`)
   - `image_id`, `image_path`, `image_source`, `source_detail`, `licence`, `consent_verified`

## 4. Dual-Annotator Workflow [AI/ML §6.3; SRS FR-118]

1. Annotator 1 and Annotator 2 label each image independently following
   [labelling-protocol.md](../../docs/specifications/labelling-protocol.md).
2. Export annotations as **JSON** (`Export → JSON`).
3. Convert to the canonical NexLens manifest and check inter-annotator agreement:

```bash
cd ml
python -m labelling.converter --input path/to/export.json --output datasets/eval_manifest.json --split eval
python -m labelling.agreement --manifest datasets/eval_manifest.json
```

4. If Krippendorff's α < 0.75 or any items are flagged for adjudication, resolve
   disagreements jointly and update `ground_truth_domains` and `adjudication_notes`
   in the manifest.
