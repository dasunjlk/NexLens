# AI/ML Design

| | |
|---|---|
| **Document** | AI/ML Design |
| **Owner** | AI Lead |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | design.md, testing.md, decisions.md, specifications/ai-ml-design-nexlens-v1.0.pdf, specifications/labelling-protocol.md |


Condensed from the AI/ML Design Specification ([AI/ML]; the PDF in
[specifications/](specifications/) is authoritative), plus SRS requirements and the Brief's research
objective.

## 1. Domain router

The router infers the recognition domain from an unlabelled image; the user never selects a domain
before capture [SRS FR-25; Brief §1]. It supports two interchangeable inference strategies,
selectable by configuration [SRS FR-29; AI/ML §4.5]:

1. **Vision-model classifier** — mobile multi-label classifier (MobileNetV3 / EfficientNet-Lite, or
   MobileCLIP-S0 with a linear head) [AI/ML §4.5].
2. **Deterministic pre-filter** — barcode and OCR detection resolves clear cases directly; a model
   runs only on unresolved candidates [AI/ML §4.5; HLD ADR-05].

Both produce ranked domain predictions with calibrated confidence (temperature scaling on the
validation set) [AI/ML §4.5]. Below the configurable threshold the router returns an unresolved
result and the user is prompted (ranked candidates + general-description fallback, which is not a
sixth domain) [SRS FR-27, FR-28, FR-31; AI/ML §4.5]. Multiple domains above the threshold run in
parallel and aggregate [SRS FR-30 [E]]. Pipelines register through a registry so domains can be
added or replaced without touching router, conversation layer or history [SRS FR-35; NFR-57].

## 2. Strategies compared (research objective)

The labelled benchmark is run by three strategies: the vision-model classifier, the deterministic
pre-filter, and a manual domain-selection baseline [AI/ML §9; HLD §8.5; Brief §3]. Metrics logged
per strategy: prediction accuracy, per-domain confusion matrices, end-to-end latency, cost per
request, and the confidence threshold at which prompting outperforms automatic selection
[Brief §3; SRS FR-113–115; AI/ML §9].

## 3. Dataset plan

- **Public datasets** (general tasks): COCO and Open Images (detection), ICDAR (OCR evaluation),
  Food-101 (dish reference; local dishes come from project images), PlantNet-300K / iNaturalist
  (species evaluation), im2latex-100k (printed-equation evaluation). Deliberately not used:
  CROHME (handwritten) and SynthText (OCR models are not trained). Wikidata is a knowledge source,
  not a dataset [AI/ML §6.1].
- **Project-specific data**: ~200 curated images per recognition domain for fine-tuning
  [AI/ML §6.2; SRS §2.5.3], collected under varied lighting/angles/quality [AI/ML §6.2], plus
  consented user contributions (metadata-free, sensitive-filtered, Wi-Fi-queued) [SRS FR-106–112;
  AI/ML §6.1].
- **Splits**: fine-tuning set ≈ 80/20 train/validation; a separately curated evaluation benchmark
  never used for training or tuning [AI/ML §6.4].

> **Conflict CF-2 (benchmark size).** Brief §3 and HLD §8.5 say "approximately 200 images";
> AI/ML §9 says "about 300 images, including at least 40 multi-label examples". Unresolved —
> needs a ruling (owner: AI Lead) before dataset batch planning (T012/T027/T055).

## 4. Labelling protocol

Two independent annotators label the evaluation benchmark; inter-annotator agreement is computed;
disagreements are discussed before finalising labels; standard guidelines and periodic quality
checks apply [AI/ML §6.3; SRS FR-118]. Multi-label domain annotation is used because a single image
may belong to several domains; the correct domain for ambiguous subjects is decided by the labelling
protocol in the annotation guide [AI/ML §6.3; SRS §2.2.2.6]. The written protocol itself is a
feasibility gate before any annotation [Brief §7 gate 3; HLD OI-06] — content
**TBD (owner: AI Lead)** in [specifications/labelling-protocol.md](specifications/labelling-protocol.md).
Evaluation-dataset records must hold both annotator labels, ground-truth domain and image source
[SRS DR-12].

## 5. Model table (condensed)

Provisional, baseline-dependent targets from [AI/ML §5]; confirmed or revised after baseline
measurement [AI/ML §5, §9; SRS C-10/C-11]. Full table with licence column: [AI/ML §5].

| Component | Selected model | Runs on | Provisional target |
|---|---|---|---|
| Domain router | Mobile backbone (MobileNetV3 / EfficientNet-Lite / MobileCLIP-S0) + linear head | Edge | Macro-F1 ≥ 0.85; ECE ≤ 0.10; ≤ 20 MB INT8; ≤ 150 ms [AI/ML §5] |
| Region detector (optional) | YOLO-family nano or MobileNet SSD | Edge | mAP@0.5 ≥ 0.60 on 5 classes; dropped if no measurable gain [AI/ML §5] |
| Barcode decoder | ML Kit Barcode Scanning | Edge | Decode ≥ 95% readable; 0 invalid check digits [AI/ML §5] |
| On-device OCR | ML Kit Text Recognition v2 | Edge | CER ≤ 5%, WER ≤ 10% printed Latin; ≤ 300 ms [AI/ML §5] |
| VLM OCR escalation | Gemini Flash API | Cloud | CER ≤ 3% on escalated set [AI/ML §5] |
| Equation parser | Gemini Flash API → SymPy parser | Cloud | Expression exact-match ≥ 85% [AI/ML §5] |
| Symbolic solver | SymPy on the proxy | Cloud (proxy) | 100% correct given correct parse [AI/ML §5] |
| Food recognition | Gemini Flash API | Cloud | Top-1 ≥ 60%, top-3 ≥ 80% [AI/ML §5] |
| Plant identification | Pl@ntNet API | Cloud | Top-5 ≥ 80% [AI/ML §5] |
| Animal identification | Gemini Flash API | Cloud | Top-3 ≥ 70%; low confidence stated [AI/ML §5] |
| Translation | ML Kit Translation (offline packs) | Cloud (packs) | Qualitative adequacy [AI/ML §5] |
| Sensitive-content / PII filter | ML Kit Face Detection + text PII rules | Edge | Recall ≥ 90% on PII test set [AI/ML §5] |
| Text embedding (history search) | MiniLM-class encoder INT8; ObjectBox index | Edge | Recall@5 ≥ 85% [AI/ML §5] |
| Product fallback (no barcode) | Label OCR → Open Food Facts text search | Edge + cloud | Top-3 ≥ 60%, flagged low-confidence [AI/ML §5] |
| Knowledge matcher | Wikidata API + text-embedding rerank | Cloud | Precision@1 ≥ 85% [AI/ML §5] |
| Response generation | Gemini Flash API with result as context | Cloud | Unsupported-claim ≤ 5% [AI/ML §5] |

## 6. Training and learning strategy

Pre-trained-first approach with transfer learning; fine-tuning only where it helps, using the
curated developer dataset and labelled validation with early stopping; every fine-tuned model is
versioned, benchmark-evaluated before inclusion, and the version is recorded in every result
[AI/ML §7.1–7.3; SRS NFR-63; FR-78 [E]]. Augmentation per [AI/ML §6.4/§7.4] — flipping never applied
to text, document or equation images. Hyperparameters include the router uncertainty threshold,
NMS, embedding-similarity and knowledge thresholds, and calibration temperature [AI/ML §7.5].
Post-training quantization (INT8, where feasible INT4) with re-evaluation against the full-precision
model before acceptance; models run on CPU with GPU/NPU when available; versions, endpoints and
thresholds live in configuration so models are replaceable without code changes [AI/ML §7.6;
SRS FR-71, FR-77; NFR-58].

## 7. Experiment tracking and evaluation harness

Experiment and metric tracking with Weights & Biases; annotation with Label Studio (two-annotator
agreement); training compute on Kaggle Notebooks with Colab backup [HLD §5.6; AI/ML via HLD §5.6].
Evaluation harness: separate repository tool run against the test environment (optionally CI),
comparing classifier vs pre-filter vs manual baseline; outputs domain accuracy, per-domain confusion
matrices, latency and cost per request, and the prompt-vs-auto threshold [HLD §8.5; SRS FR-113–118].
Leakage control, offline fixtures, quantized-model comparison and grounded-conversation question
sets per [AI/ML §9].

## Conflicts

- **CF-2** benchmark size 200 vs 300 images (see §3).
- **CF-3 (flora/fauna fallback).** HLD §6.2 and §9.2 describe an on-device flora/fauna fallback
  model when Pl@ntNet is exhausted or offline; AI/ML §3.3 states plant and animal recognition need
  Gemini Flash or Pl@ntNet and are unavailable offline, and the AI/ML §5 model table defines no
  on-device species model. Unresolved — owner: AI Lead. Until ruled, implementers should not build
  an on-device species fallback.

## Open Questions

- Benchmark size (CF-2) and accuracy goal [SRS C-11] — owner: AI Lead.
- Router threshold and cascade budget values [SRS C-12; HLD OI-14] — owner: AI Lead / Project Manager.
- Dataset provenance, ethics and consent records [SRS C-20; HLD OI-05] — owner: Compliance Officer.
- Labelling protocol content (gate 3) — owner: AI Lead.
- Supported non-English language list [SRS FR-43; C-13] — owner: Product Owner.
