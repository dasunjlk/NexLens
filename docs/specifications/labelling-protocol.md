---
title: Labelling Protocol
owner: AI Lead
status: agreed
version: 1.0
last_updated: 2026-11-25
related: [../ml.md, ../product.md, ../../ml/labelling/README.md]
---

# Labelling Protocol

Feasibility gate 3: a written definition of the correct domain for ambiguous subjects, agreed
**before any annotation takes place** [Brief §7; HLD OI-06]. This document records both the
constraints fixed by the authoritative specifications and the team's agreed annotation rules
(decided 2026-11-25).

## 1. Fixed by the sources

- Each image receives zero or more domain labels (multi-label), because a single image may belong
  to multiple domains (e.g. cereal box = Packaged Product + Text) [AI/ML §6.3; SRS §2.2.2.6].
- Canonical domain label IDs (matching `RecognitionDomain` in `backend/app/schemas/contracts.py`):
  `text`, `packaged_product`, `prepared_food`, `flora_fauna`, `equation` [AI/ML §6.3].
- Two independent annotators label the evaluation benchmark; inter-annotator agreement is computed;
  disagreements are discussed before labels are finalised; standard guidelines and periodic quality
  checks apply [AI/ML §6.3; SRS FR-118].
- The ground-truth domain for ambiguous objects is decided by this protocol [SRS §2.2.2.6].
- The evaluation dataset must record, per image: both annotators' labels, ground-truth domain(s),
  and image source [SRS DR-12].
- A small number of handwritten samples may exist only as negative samples to test detection of
  unsupported handwriting; they are never recognition training data [AI/ML §6.1].
- General description is a fallback, not a sixth domain — it therefore has no ground-truth domain
  label [SRS §2.2.2.6; AI/ML §1.2].

## 2. Tie-break rules for ambiguous archetypes [Brief §3] (agreed 2026-11-25)

When an image spans multiple visual cues, annotators apply the following rules:

| Archetype | Rule | Canonical labels |
|---|---|---|
| Restaurant / cafe menu | Text-only menu → `text` only. Menu with prominent dish photographs → `text` + `prepared_food`. | `text` (or `text`, `prepared_food`) |
| Cereal / packaged food box | Retail box with barcode or brand/packaging → `packaged_product`; add `text` if a readable nutrition/ingredients/instructions block is prominent; add `prepared_food` only if a plated serving is the primary subject. | `packaged_product` (+ `text`, optionally `prepared_food`) |
| Textbook / worksheet page | Prose-only printed page → `text`. Page containing printed mathematical expressions or formulas → `text` + `equation`. | `text` (or `text`, `equation`) |
| Seed packet / plant tag | Retail packet/tag → `packaged_product`; add `flora_fauna` when a plant/flower photo is prominent; add `text` when planting instructions are central and readable. | `packaged_product` (+ `flora_fauna`, `text`) |

General rule: assign a domain label only if the subject for that domain is clearly visible and
actionable by the corresponding pipeline (not incidental background clutter).

## 3. Minimum crop and quality criteria [AI/ML §6.2] (agreed 2026-11-25)

An image is **labelable** (`is_labelable = true`) only when all of the following hold:
- Primary subject occupies at least ~15% of the frame area.
- Subject is in usable focus (no severe motion blur or defocus that prevents human identification).
- Primary subject is not heavily occluded or cropped beyond recognition.

Images failing these criteria are marked `is_labelable = false` (flag `unlabelable_low_quality`)
with an optional note and are excluded from ground-truth domain scoring.

## 4. General description and negative samples [SRS §2.2.2.6; AI/ML §6.1] (agreed 2026-11-25)

- **General description fallback**: Scenes that do not belong to any of the five domains (e.g. a
  chair, street sign without actionable text, landscape) are retained in a separate evaluation
  slice with `domains = []` and `is_general_fallback = true` so the evaluation harness (T009) can
  measure router uncertainty and fallback behaviour. They are never given a sixth domain label.
- **Handwritten negative samples**: Images of handwritten notes or equations are tagged
  `is_handwritten_negative = true` (`handwritten_negative` flag) for evaluation-only negative
  testing and are never included in training splits [AI/ML §6.1].

## 5. Agreement metric and adjudication [AI/ML §6.3; SRS FR-118] (agreed 2026-11-25)

- **Primary metric**: Multi-label **Krippendorff's α** using Jaccard distance across the 5 domain
  labels, with a minimum acceptable threshold of **α ≥ 0.75** per evaluation batch.
- **Secondary metric**: Per-domain **Cohen's κ** and exact-match agreement rate are reported
  alongside α to identify which domain boundaries cause disagreement.
- **Adjudication**: Any image where `annotator_1` and `annotator_2` differ on domain labels or
  flags is reviewed jointly by both annotators (or AI Lead tie-break) before `ground_truth_domains`
  and `adjudication_notes` are finalised.

## 6. Labelling tool and export format [HLD §5.6] (agreed 2026-11-25)

- **Tool**: **Label Studio** running locally via Docker Compose (`ml/labelling/docker-compose.yml`)
  with the shared interface config (`ml/labelling/label_studio_config.xml`).
- **Export & canonical format**: Label Studio exports JSON, which is converted by
  `ml/labelling/converter.py` into the canonical NexLens manifest JSON validated by Pydantic v2
  models in `ml/labelling/schema.py`.

## 7. Dataset provenance and consent records [Brief §7 gate 5; SRS DR-12, C-20] (agreed 2026-11-25)

Every dataset record must capture:
- `image_source`: one of `team_capture`, `public_dataset`, `consented_user`.
- `source_detail`: dataset name/ID, device/capture session ID, or anonymised batch reference.
- `licence`: applicable licence (e.g. `CC-BY-4.0`, `Team-Internal`, `User-Consented`).
- `consent_verified`: boolean confirming no unconsented PII or third-party restricted content.
