---
title: T008 Label Schema and Labelling Tool Setup — Study Note
task_id: T008
sprint: SP01
branch: 21-t008-label-schema-and-labelling-tool-setup
owner: Dasun
status: review
version: 1.0
last_updated: 2026-11-25
related_docs: [../ml.md, ../specifications/labelling-protocol.md, ../setup.md, ../changelog.md]
requirements: [SRS DR-12, SRS FR-118, SRS C-20, AI/ML §6.1-6.3, Brief §7 gate 3]
interfaces: [none]
---

# T008 Label Schema and Labelling Tool Setup

## 1. Purpose
- T008 establishes the written labelling protocol (Feasibility Gate 3), canonical dataset label schema, local Label Studio configuration, and export/agreement tooling before any dataset collection or evaluation begins. [Doc] (docs/task.md; docs/specifications/labelling-protocol.md)
- It sits upstream of **T009 (Evaluation harness)** and **T010 (Dataset batch 1 — first 50 images)**, providing the validated manifest format and inter-annotator agreement (IAA) gate they depend on. [Doc] (docs/task.md; docs/project-management/NexLens_Sprint_Plan.md, SP01)
- Linked requirements: **SRS DR-12** (recording both annotators' labels, ground-truth domain, and image source), **SRS FR-118** (two-annotator benchmark labelling and agreement checks), **SRS C-20** (provenance/consent), and **Brief §7 gate 3** / **HLD OI-06** (written labelling protocol before annotation). [Doc]

## 2. Scope
- In scope:
  - Resolving the 6 `TBD` items in `docs/specifications/labelling-protocol.md` (tie-break rules, quality criteria, general-fallback/handwriting handling, IAA metric/threshold, Label Studio export format, provenance/consent). [Doc] (docs/specifications/labelling-protocol.md)
  - Pydantic v2 schema (`ml/labelling/schema.py`) aligned with `RecognitionDomain` in `backend/app/schemas/contracts.py`. [Doc] (ml/labelling/schema.py; backend/app/schemas/contracts.py)
  - Local Label Studio XML interface, Docker Compose setup, and annotation guide (`ml/labelling/`). [Doc] (ml/labelling/README.md)
  - Label Studio JSON export converter (`ml/labelling/converter.py`) and pure-Python IAA calculator (`ml/labelling/agreement.py`). [Doc]
  - Unit tests (`ml/tests/`) and `ml` CI job (`.github/workflows/ci.yml`). [Doc]
- Explicitly out of scope:
  - Collecting or labelling the first 50 real images (T010) or computing evaluation accuracy/confusion matrices/latency (T009). [Doc] (docs/task.md)
  - Handwritten recognition training data (handwritten samples are evaluation-only negative samples per AI/ML §6.1). [Doc] (docs/ml.md)

## 3. Concepts and How It Works
- **Multi-label domain schema (`DomainLabel`)**: Every image can carry zero or more of the 5 canonical domains (`text`, `packaged_product`, `prepared_food`, `flora_fauna`, `equation`), matching `RecognitionDomain` so T009 can compare router predictions directly against ground truth. [Doc] (ml/labelling/schema.py; backend/app/schemas/contracts.py)
- **General-description fallback & unlabelable flags**: General description is not a sixth domain [SRS §2.2.2.6; AI/ML §1.2]. Scenes with no domain match are marked `is_general_fallback = true` with `domains = []`; low-quality/occluded images are marked `is_labelable = false` with `domains = []`. [Doc] (docs/specifications/labelling-protocol.md)
- **Dual-annotator adjudication (`converter.py`)**: Label Studio JSON exports are parsed per task, cancelled annotations are ignored, up to 2 distinct annotators are mapped to `annotator_1` and `annotator_2`, agreed submissions populate `ground_truth_domains` directly, and disagreements are flagged with `NEEDS_ADJUDICATION`. [Doc] (ml/labelling/converter.py)
- **Inter-annotator agreement (`agreement.py`)**: Computes exact-match rate, per-domain binary **Cohen's κ**, and multi-label **Krippendorff's α** using Jaccard distance ($d(A, B) = 1 - |A \cap B| / |A \cup B|$, $0$ when both sets are empty), checking against the agreed **α ≥ 0.75** threshold. [Doc] (ml/labelling/agreement.py; docs/specifications/labelling-protocol.md)

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Label Studio JSON export | JSON list of task dicts | 1–2 active annotations/task | Parsed by `converter.py` (`domains`, `flags`, `notes`). [Doc] |
| Out | `DatasetManifest` | Pydantic JSON (`ml/labelling/schema.py`) | `split` ∈ `{train, val, eval}` | Unique `image_id`s; SRS DR-12 provenance & dual-annotator fields. [Doc] |
| Out | `AgreementReport` | Pydantic JSON (`ml/labelling/agreement.py`) | `α` ∈ `[-1.0, 1.0]`, `κ` ∈ `[-1.0, 1.0]` | Exits `0` if `α >= 0.75`, else `1`; lists `disagreement_image_ids`. [Doc] |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| A: Local Label Studio (Docker) + Pydantic v2 + pure-Python IAA | Matches HLD §5.6; keeps images off third-party clouds; zero heavy ML deps for CI | Requires Docker locally for annotators | Apache-2.0 (Label Studio) / MIT (Pydantic); \$0 | **ADD** [Doc] (ml/labelling/docker-compose.yml) |
| B: Cloud-hosted annotation SaaS | No local Docker setup | Risks uploading unconsented/raw images outside local boundary [HLD §8.1] | SaaS pricing / privacy risk | **REJECT** [Inferred] |

## 6. Decision
- **Chosen approach:** ADD — Local Dockerized Label Studio with Pydantic v2 manifest validation and pure-Python Krippendorff's α / Cohen's κ tooling. [Doc]
- **Reason:** Satisfies HLD §5.6 (Label Studio), SRS DR-12 / FR-118 (dual-annotator records + IAA), and local-first privacy while keeping `ml/` lightweight in CI. [Doc]
- **ADR:** Consistent with [ADR-02](../decisions.md#adr-02-local-history-with-supabase-limited-to-authentication-consent-and-training-data) (local-first data handling). [Doc]

## 7. Implementation Notes
- Dependencies: `pydantic>=2.0,<3.0` in `ml/requirements.txt` (MIT licence, matching `backend/requirements.txt`). [Doc] (ml/requirements.txt)
- Configuration: Default IAA threshold `0.75` (`DEFAULT_ALPHA_THRESHOLD` in `ml/labelling/agreement.py`), overridable via `--threshold`. [Doc] (ml/labelling/agreement.py)
- Gotcha: `ruff check` flagged `UP017` (`datetime.UTC` alias) on `datetime.now(timezone.utc)` and `ruff format` reformatted long list comprehensions; both resolved before commit. [Test]
- Key paths: `ml/labelling/{schema,converter,agreement}.py`, `ml/labelling/label_studio_config.xml`, `ml/labelling/docker-compose.yml`, `ml/tests/test_{schema,converter,agreement}.py`. [Doc]

## 8. Limits and Risks
- `converter.py` enforces at most 2 distinct annotators per task; tasks with >2 active annotators raise `ValueError`. [Doc] (ml/labelling/converter.py)
- Risk **R17** (labelling disagreement on ambiguous images) is mitigated by the written tie-break rules in `labelling-protocol.md` §2 and the α ≥ 0.75 gate + adjudication workflow. [Doc] (docs/risks.md; docs/specifications/labelling-protocol.md)
- No real images are included in T008; dataset provenance/consent verification for actual batches remains gated on T010. [Doc] (docs/task.md)

## 9. Verification and Evidence
- `ruff check ml`: passed (`All checks passed!`). [Test]
- `ruff format --check ml`: passed (`9 files already formatted`). [Test]
- `pytest ml/tests -v` (Python 3.11.9, Pydantic v2): **18/18 tests passed** in `0.32s`. [Test]
- `xml.etree.ElementTree.parse("ml/labelling/label_studio_config.xml")`: passed (`XML valid`). [Test]
- Evidence files: N/A for T008 — `docs/evidence/README.md` specifies first evidence lands with T009/T036 (and dataset manifests/IAA reports with T010/T025). [Doc] (docs/evidence/README.md)
- Unverified locally: `mypy labelling tests`, `pytest-cov`, and `black --check .` (to be verified by the `ml` job in `.github/workflows/ci.yml` on PR). [Inferred]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | No interface contract changed. [Inferred] |
| `docs/specifications/labelling-protocol.md` & `README.md` | yes | Agreed all 6 protocol items (owner: AI Lead). [Doc] |
| `.github/workflows/ci.yml`, `docs/setup.md`, `docs/changelog.md` | yes | Added `ml` CI job, test command, and T008 changelog entry. [Doc] |

## 11. Sources
1. Team Cyclops, `docs/specifications/labelling-protocol.md` (v1.0, 2026-11-25). [Doc]
2. Team Cyclops, `docs/ml.md` (§3–§4, §7) and `docs/task.md` (T008–T010). [Doc]
3. Team Cyclops, `backend/app/schemas/contracts.py` (`RecognitionDomain`). [Doc]
4. Local `ruff` and `pytest` runs on `ml/tests/` (2026-11-25). [Test]

## 12. Open Questions
- Team/AI Lead sign-off on PR `#21` confirming the agreed `labelling-protocol.md` thresholds (α ≥ 0.75) before T010 image collection begins. [Doc]
