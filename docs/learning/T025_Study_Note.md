---
title: T025 Batch 2 Dataset Collection and Annotation — Study Note
task_id: T025
sprint: SP002
branch: 38-batch2-dataset-annotation
owner: Pawani
status: review
version: 0.1
last_updated: 2026-12-21
related_docs: [../design.md, ../task.md, ../changelog.md]
requirements: ["Prepared labeled dataset batch with manifest, Label Studio tasks, and annotations"]
interfaces: []
---

# T025 Batch 2 Dataset Collection and Annotation

## 1. Purpose
- TXXX prepares the second labeled image batch for NexLens domain inference model development.
- It provides a version-controlled dataset package containing image metadata, Label Studio task definitions, and human annotations.
- The prepared dataset supports future ML experiments for image domain classification:
  Text, Packaged Product, Prepared Food, Flora and Fauna, and Equation.

## 2. Scope

- In scope (Dataset Preparation & Annotation):
  - Collection of 100 images for Batch 2.
  - Organization of images under `ml/datasets/raw/batch2/`.
  - Creation of Label Studio task definitions (`tasks_batch2.json`).
  - Manual annotation of all images using Label Studio.
  - Export of annotation results (`batch2_annotator1.json`).
  - Generation of dataset manifest (`batch2_manifest.csv`).
  - Ensuring raw images are excluded from Git tracking.

- Out of scope:
  - Model training and evaluation.
  - Dataset augmentation.
  - Final ML pipeline integration.
  - Image storage in Git repository.

## 3. Concepts and How It Works

- **Dataset Structure:**
  - Raw images are stored locally under:
    ```
    ml/datasets/raw/batch2/
    ```
  - Raw images are ignored by Git because large datasets should not be versioned.

- **Manifest File:**
  - `batch2_manifest.csv` stores metadata for each image:
    - image ID
    - original filename
    - source information
    - license/consent information
    - domain label information.

- **Label Studio Workflow:**
