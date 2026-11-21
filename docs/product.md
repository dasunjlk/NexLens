# Product Definition

| | |
|---|---|
| **Document** | Product Definition |
| **Owner** | Product Owner |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | README.md, specifications/srs-nexlens-v1.0.pdf, NexLens_Sprint_Plan.md |


Sources: Project Brief ("Brief"), SRS, HLD, AI/ML specification (see
[specifications/](specifications/)). Every derived statement is cited; unknowns are marked
TBD (owner: \<role\>) and repeated under Open Questions.

## 1. Vision

NexLens is a context-aware visual recognition assistant for Android smartphones and tablets. The
user captures an image; the system determines what kind of subject it is looking at, returns a
structured result appropriate to that subject, and accepts natural-language follow-up questions
grounded in that result [Brief §1; SRS §1.1, §2.2.1]. The user never selects a domain before
capture; ambiguity degrades gracefully into a prompt or a general description rather than a guess
[Brief §1; SRS §2.2.1].

## 2. Users

| ID | User class | Characteristics | Core capabilities |
|---|---|---|---|
| UCL-1 | General everyday user (main) | Non-technical owners wanting instant feedback on one snapshot [SRS §2.3] | Domain recognition, all five pipelines, grounded dialogue, local context [SRS §2.3] |
| UCL-2 | Student and learner | Uses printed notes, books, worksheets [SRS §2.3] | Text & Equation domains, document scanning, multilingual text, export, TTS [SRS §2.3] |
| UCL-3 | Buyer / health-conscious consumer | In a hurry, sometimes bad connectivity [SRS §2.3] | Packaged Product domain, unknown-barcode fallback, comparison, offers, history search [SRS §2.3] |
| UCL-4 | Cook and food lover | Wants dish identity and recipe [SRS §2.3] | Prepared Food domain, multilabel menu routing, grounded dialogue [SRS §2.3] |
| UCL-5 | Nature lover and hobbyist | Outdoors, varied lighting/connectivity [SRS §2.3] | Flora & Fauna domain, real-time video recognition, local inference, local history [SRS §2.3] |
| UCL-6 | Developers, reviewers, sustainabilizers | Team, annotators, maintainers; not end users [SRS §2.3] | Evaluation harness, pluggable pipeline API, logging, fine-tuning process [SRS §2.3] |

## 3. Recognition domains

| Domain | Input | Output | Primary data source |
|---|---|---|---|
| Text | Printed or displayed text [Brief §2; SRS §2.2.2.1] | Transcription, translation, summary, explanation [Brief §2] | On-device OCR + vision-language OCR escalation [AI/ML §4.3] |
| Packaged Product | EAN / UPC / ISBN barcode [Brief §2; SRS §2.2.2.2] | Product/publication record, nutrition or bibliographic detail [Brief §2] | Open Food Facts, Open Library [Brief §2; SRS IR-31/32] |
| Prepared Food | Plated or served food [Brief §2; SRS §2.2.2.3] | Probable dish, likely ingredients, representative recipe (estimates) [Brief §2] | Vision-language model [Brief §2; AI/ML §5] |
| Flora & Fauna | Plant, leaf, flower or animal [Brief §2; SRS §2.2.2.4] | Ranked species candidates with confidence, care/habitat notes [Brief §2] | Pl@ntNet API (plants), vision-language model (animals) [SRS §2.2.2.4; AI/ML §5] |
| Equation | Printed mathematical expression [Brief §2; SRS §2.2.2.5] | Parsed expression and step-by-step solution [Brief §2] | Vision-language model + symbolic solver [Brief §2; AI/ML §5] |

General object recognition is deliberately not a domain; it is the fallback behaviour when domain
confidence falls below threshold [Brief §2; SRS §2.2.2.6].

## 4. Scope

### 4.1 In scope (core baseline)

Client-side capture and preprocessing; automatic domain inference with a calibrated-confidence
uncertainty path; the five recognition pipelines behind a common interface; grounded follow-up
dialogue; local session result cache; evaluation dataset and benchmarking; user accounts and online
authentication via Supabase [SRS §1.4.1].

### 4.2 In scope (extended features, tagged [E])

Fine-tuned custom models (~200 images per domain, offline training); on-device quantized (INT8/INT4)
inference; continuous video recognition; text-form multilingual support; multi-image reasoning with
multi-label routing; unknown-barcode fallback; perspective-corrected document scanning; TTS audio;
JSON/PDF export; semantic vector search on local history; multi-item comparison; cost-aware adaptive
model cascade; training-data contribution with revocable consent; product offer display
[SRS §1.4.1].

### 4.3 Out of scope

Cloud sync / remote hosting of captures and history; handwritten text and equations; e-commerce
scraping, affiliate links, payments (informational offers only, via Offer Enrichment); any recognition
domain beyond the five [SRS §1.4.1; SRS §1.4.2]. Data locality is a constraint, not a feature:
captures, results, history and vector indexes stay on-device [SRS §2.5.1].

> **Conflict CF-1 (recorded, unresolved here).** The Brief's out-of-scope list (§5) excludes user
> accounts, model training, on-device inference, continuous video and non-English support, while the
> SRS §1.4.1 includes them and Sprint Plan SP04–SP05 schedule them (T053/T054/T059/T072/T075). The
> SRS is the later, approved baseline [SRS Approval page]; the conflict is logged in
> [decisions.md](decisions.md) §Conflicts and needs a scope ruling before implementation of the
> affected tasks. Do not resolve silently [AGENTS.md].

## 5. Success measures

- Domain inference accuracy against a human-labelled ground-truth set; per-domain confusion matrix;
  end-to-end latency and cost per request vs manual domain selection; the confidence threshold at
  which prompting the user outperforms automatic selection [Brief §3; AI/ML §9].
- Minimum required accuracy is set only after baseline measurement [SRS NFR-16; SRS C-11].
- Performance targets at the 95th percentile on target devices [SRS §5.1] (values provisional until
  measured, [SRS C-10]).
- Usability: SUS ≥ 68 and 90% task success with ≥ 5 participants [SRS NFR-44].
- Reliability: ≥ 99% crash-free sessions on the test device set [SRS NFR-55].

## 6. Objectives

O1 automatic domain inference with an uncertainty path; O2 accurate structured results in all five
domains; O3 grounded contextual follow-up; O5 edge-first computation with deterministic escalation;
O6 wide usability and multimodality; O7 result reusability and management; O8 empirical
benchmarking of at least two inference algorithms; O9 modular design isolating pipelines behind one
interface [SRS §1.4.3].

## 7. Feasibility gates

Each gate must be verified and recorded before implementation begins; an unresolved gate is a scope
decision, not a deferrable task [Brief §7].

| # | Gate | Source | Status (2026-11-21) |
|---|---|---|---|
| 1 | External service verification (reachability, free-tier limits, licensing) | Brief §7; HLD OI-01 | In progress — smoke tests T004/T005 scheduled SP00 [Sprint Plan §3] |
| 2 | Operating cost ceiling with named owner | Brief §7; HLD OI-02 | Open — TBD (owner: Project Manager) |
| 3 | Labelling protocol for ambiguous subjects | Brief §7; HLD OI-06 | Open — see [specifications/labelling-protocol.md](specifications/labelling-protocol.md) |
| 4 | Conversation persistence boundary | Brief §7; HLD OI-07 | Decided per capture [HLD ADR-07, §4.4]; SRS C-16 still open — see [design.md](design.md) §Conflicts |
| 5 | Dataset provenance and ethics | Brief §7; HLD OI-05 | Open — TBD (owner: Compliance Officer) |
| 6 | Target device set incl. one lower-specification handset | Brief §7; HLD OI-08 | Open — TBD (owner: QA Lead) |

## Open Questions

- Scope ruling on extended features (CF-1) — owner: Product Owner with supervisors.
- Spending ceiling value and owner for the cloud-model budget — owner: Project Manager (gate 2).
- Labelling protocol content — owner: AI Lead (gate 3).
- Offer-enrichment provider choice or drop — owner: Product Owner (HLD OI-03).
- Confirm conversation-context boundary in the SRS (C-16) — owner: System Architect.
