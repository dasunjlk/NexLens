# System Design

| | |
|---|---|
| **Document** | System Design |
| **Owner** | System Architect |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | product.md, ml.md, decisions.md, specifications/hld-nexlens-v1.0.pdf, specifications/interface-contracts.md |


Condensed, implementation-oriented view of the High-Level Design ([HLD]; the PDF in
[specifications/](specifications/) remains authoritative). Sources: HLD, SRS, AI/ML specification,
Brief.

## 1. Architectural style

Edge-first hybrid: capture, perception, routing and most recognition run on-device; the cloud is
used only for escalations (complexity, low confidence) and external data lookup; all cloud requests
pass through a stateless proxy that stores no user data [HLD §2.1; AI/ML §3.1]. Two boundaries —
on-device (capture, preprocessing, perception, router, on-device models, conversation context,
local history) and external (proxy, cloud multimodal model, product/botanical/offer APIs,
authentication, Supabase) — and only scrubbed data crosses them [HLD §2.1]. Structural principles:
layered; pluggable pipelines; contract-first via I1–I7; fail-soft degradation [HLD §2.1].

## 2. Subsystems and interfaces

Major subsystems [SRS §2.1.2]:

| ID | Subsystem | Responsibility (summary) |
|---|---|---|
| SS1 | Capture and On-device Perception | Input processing, session context, camera capture, preprocessing, object detection, barcode decoding, on-device OCR, sensitive-content and PII filtering, request preparation, scene decomposition [SRS §2.1.2] |
| SS2 | Visual Representation and Retrieval | Image/video embeddings, nearest-neighbour search, geometrical re-ranking, product and instance indices [SRS §2.1.2] |
| SS3 | Text, Language and Knowledge | Image-text joint embedding, OCR, layout analysis, entity extraction, translation, overlay rendering, knowledge matching, text retrieval [SRS §2.1.2] |
| SS4 | Routing, Fusion, Enrichment & Interaction | Domain router, candidate fusion, query orchestration, enrichment, synthesis and safety filter, response composition, follow-up loop, local history [SRS §2.1.2] |
| — | Cross-cutting | Local database (history, vector index, user profile), model cascade, evaluation harness [SRS §2.1.2] |

HLD implementation modules map onto these subsystems (3.1 Capture and Preprocessing, 3.2 Continuous
Video Processing, 3.3 On-Device Perception and PII Scrubbing, 3.4 Visual Embedding and Retrieval,
3.5 Text/Language/Translation, 3.6 Domain Router and Uncertainty Fallback, 3.7 Multi-Image Reasoning,
3.8.1–3.8.5 the five pipelines, 3.9 Offer Enrichment and Comparison, 3.10 Cost-Aware Model Cascade,
3.11 Grounded Conversation Layer, 3.12 Local History and Semantic Search, 3.13 Model Training
Pipeline, 3.14 Account and Authentication, 3.15 Result Export and TTS) [HLD §3].

## 3. Interface contracts (I1–I7)

| ID | Source → Target | Content |
|---|---|---|
| I1 | SS1 → SS4 (Capture/Perception → Routing) | Scene-wide image, object crops, text-region crops, quality score, context envelope [SRS §2.1.2; HLD §2.3.2] |
| I2 | SS4 → SS2 (Routing → Visual Recognition) | Object crops, optional video clip, dispatch flags [HLD §2.3.2] |
| I3 | SS4 → SS3 (Routing → Language Recognition) | Text-region crops, image plus added text for multi-input queries [HLD §2.3.2] |
| I4 | SS3 → SS2 (Language → Visual) | Fused image-text query vector for retrieval [HLD §2.3.2] |
| I5 | SS2 → SS4 (Visual Recognition → Routing) | Scored visual candidates, video queries [HLD §2.3.2] |
| I6 | SS3 → SS4 (Language Recognition → Routing) | Entity and text candidates, structured entities, translation overlay (bypasses ranking) [HLD §2.3.2] |
| I7 | SS1 → UI (Capture/Perception → UI) | Tracking anchors and barcode action chips; stay on device [HLD §2.3.2] |

Field-level data contracts (names, formats, confidence value conventions) are required by SRS IR-42
and are **TBD (owner: System Architect)**, agreed between the owners of both sides of each interface
[HLD OI-13]. Draft living document: [specifications/interface-contracts.md](specifications/interface-contracts.md).
Router output contract: ranked candidate domains with calibrated confidence, or an unresolved result
below the configurable threshold [SRS IR-40; HLD §3.6].

## 4. End-to-end data flow

Capture and preprocessing → on-device perception (barcode, regions, text, PII scrubbing) → domain
routing (above threshold: invoke pipeline(s); below: ask the user) → pipeline processing with
cascade escalation → enrichment (product records, species, offers) → fusion and response within the
unified schema → presentation (cards, overlays, actions) → grounded follow-up restricted to result
and image → persistence in local history and the semantic index [HLD §2.4; SRS §2.2.1].

## 5. Key design decisions (summary)

Full records with rationale in [decisions.md](decisions.md).

- **ADR-01** edge-first model cascade over cloud-only inference [HLD §10.1].
- **ADR-02** local history; Supabase limited to authentication, consent and training data [HLD §10.1].
- **ADR-03** stateless proxy over embedded API keys [HLD §10.1].
- **ADR-04** Flutter client (supervisor-mandated) [HLD §10.1].
- **ADR-05** deterministic pre-filter plus explicit uncertainty path in the router [HLD §10.1].
- **ADR-06** one unified response schema with pluggable pipelines [HLD §10.1].
- **ADR-07** conversation context scoped per capture [HLD §10.1].
- **ADR-08** TensorFlow/Keras training with LiteRT deployment [HLD §10.1].

### 5.1 Persistence boundary (ADR-02 in practice)

Captures, results, conversations and vector indexes live in the encrypted local database (SQLite
with drift + SQLCipher; ObjectBox vector index) [HLD §4.1, §4.2, §5.4; SRS NFR-18]. Supabase holds
only auth users, consent records and contributed training images with row-level security
[HLD §4.5; SRS DR-07/08; NFR-75]. Local entities: UserProfile, Capture, Result, Conversation/Message,
ApiCache, CostLog, ConsentRecord [HLD §4.1]. Cloud holds only authentication data, consent records
and contributed training data [HLD §4.1 Rules].

### 5.2 Conversation context boundary

One conversation per capture (or per comparison set), stored locally and rebuilt from result, image
and earlier messages; answers use only that material; older messages are summarised or dropped at a
size threshold [HLD §4.4; ADR-07].

> **Conflict CF-5.** SRS FR-82 requires the conversation to be resumable from history and SRS C-16
> asks for the boundary to be confirmed at brief level; HLD ADR-07 has decided "per capture".
> Recorded, not resolved here [SRS FR-82, C-16; HLD §4.4, §10.1].

### 5.3 Uncertainty path

The router scores all five domains and returns an unresolved result below the configurable
confidence threshold; the UI then prompts the user with ranked candidates plus a general-description
fallback (not a sixth domain); every routing decision (strategy, confidence, override, latency, cost)
is logged locally for evaluation [HLD §3.6; SRS FR-26–28, FR-31–34; AI/ML §4.5].

## 6. Technology stack (summary)

Client Flutter/Dart/Riverpod; on-device LiteRT + ML Kit (Barcode, Text, Translation, Face Detection)
+ OpenCV; local data SQLite (drift, SQLCipher) + ObjectBox; backend FastAPI proxy on Google Cloud Run
with SymPy; cloud services Supabase, Gemini Flash API, Pl@ntNet, Open Food Facts, Open Library;
model development TensorFlow/Keras, Kaggle/Colab, Label Studio, Weights & Biases; delivery GitHub /
GitHub Actions / Firebase Crashlytics / GitHub Releases [HLD §5.1–5.7]. Rationale and alternatives
considered: [HLD §5.8]. The stack table itself is normative in the HLD; changes go through
[decisions.md](decisions.md).

## 7. Deployment shape

Three isolated environments (dev / test / prod) selected via Flutter build flavors; signed APK via
GitHub Releases (AAB only if Google Play is used); proxy as a container on Cloud Run scaling to
zero; CI on every PR (format, analyze, tests, coverage gate, I1–I7 contract tests with fixtures,
secret scanning) [HLD §8.1–8.4]. Operational detail lives in [operations/](operations/) as it is
produced (T061, T086).

## Conflicts

- **CF-1 (scope).** Extended features affect modules 3.2, 3.7, 3.13 and the cascade [SRS §1.4.1;
  Brief §5]. See [product.md](product.md) §4.3.
- **CF-3 (flora/fauna fallback).** HLD §6.2/§9.2 assume an on-device flora/fauna fallback model;
  AI/ML §3.3 states plant/animal recognition needs Gemini Flash or Pl@ntNet and its model table
  (§5) defines no on-device species model. Unresolved — see [ml.md](ml.md) §Conflicts.
- **CF-4 (latency).** SRS NFR-04 allows ≤ 5 s on-device single-frame result; HLD §9.1 proposes
  < 3 s. Targets are provisional until measured on the device set [SRS C-10; HLD OI-09].

## Open Questions

- Field-level contracts for I1–I7 — owner: System Architect (OI-13), before implementation.
- Router confidence threshold value and cascade budget owner — owner: AI Lead / Project Manager (OI-14, C-12).
- APK size budget vs first-run model download — owner: Mobile Dev Lead (OI-10).
- Supabase plan, region and inactivity rules — owner: DevOps Lead (OI-11).
