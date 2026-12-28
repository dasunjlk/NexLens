# Architecture Decision Records

ADR-01…ADR-08 are stated by the HLD [HLD §10.1] and reproduced here as the project record.
ADR-09…ADR-12 record further decisions stated in the AI/ML specification. IDs use the sources'
`ADR-nn` form to stay consistent with the HLD.

## ADR template

```
## ADR-<nn>: <title>
- Status: Proposed | Accepted | Superseded by ADR-<nn>
- Context: <problem and forces>
- Decision: <what was decided>
- Reasons: <why>
- Consequences: <what this costs or enables>
- Source: <citation>
```

## ADR-01: Edge-first model cascade over cloud-only inference
- Status: Accepted [HLD §10.1]
- Context: recognition must be fast, low-cost and usable offline, but some tasks exceed small
  on-device models [HLD §10.1].
- Decision: run on-device models first; escalate to the cloud model only when confidence is low,
  the task is complex, or the device cannot handle it [HLD §10.1; SRS FR-73 [E]].
- Reasons: lower latency and cost; offline core features; less user data leaves the device [HLD §10.1].
- Consequences: two inference paths to build, test and keep consistent; cascade rules are a research
  variable [HLD §10.1].

## ADR-02: Local history with Supabase limited to authentication, consent and training data
- Status: Accepted [HLD §10.1]
- Context: the project excludes cloud synchronisation of history, but online login and consented
  training data are needed [HLD §10.1] — see Conflicts (CF-1) below.
- Decision: captures, results and conversations stay in encrypted local storage; Supabase holds
  Auth, consent records and contributed training images [HLD §10.1; SRS DR-07/08].
- Reasons: history stays private by default; cloud storage limited to actual need; simpler offline
  behaviour [HLD §10.1].
- Consequences: history is lost if app data is cleared (no sync); the privacy notice must explain
  the split [HLD §10.1].

## ADR-03: Stateless proxy over embedded API keys
- Status: Accepted [HLD §10.1]
- Context: the app calls several paid or quota-limited services [HLD §10.1].
- Decision: all third-party calls pass through a FastAPI proxy that holds the keys and stores no
  user data [HLD §10.1; AI/ML §3.1].
- Reasons: keys never ship in the app; central place for rate limits, cost ceiling and request
  validation; the same service runs the equation solver [HLD §10.1].
- Consequences: one more component to host and secure; free-tier cold starts add delay [HLD §10.1].

## ADR-04: Flutter as the client framework
- Status: Accepted [HLD §10.1]
- Context: the supervisor mandated Flutter [HLD §10.1].
- Decision: Flutter with Dart and Riverpod; Android is the primary target [HLD §10.1].
- Consequences: model inference and some vision features depend on plugins; plugin maintenance is a
  risk (see [risks.md](risks.md) R15) [HLD §10.1].

## ADR-05: Deterministic pre-filter and an explicit uncertainty path in the router
- Status: Accepted [HLD §10.1]
- Context: domain boundaries overlap (menu, cereal box, textbook page) and wrong guesses are costly [HLD §10.1].
- Decision: run barcode and text detection first; use a model only for unresolved cases; return
  "unresolved" below the confidence threshold so the user is asked instead of the system guessing
  [HLD §10.1; SRS FR-29, FR-28].
- Reasons: cheaper and faster for clear cases; supports the strategy comparison research; honest
  behaviour on ambiguous input [HLD §10.1].
- Consequences: thresholds need tuning and evaluation; the interface needs a clear prompt design [HLD §10.1].

## ADR-06: One unified response schema with pluggable domain pipelines
- Status: Accepted [HLD §10.1]
- Context: five domains must be added, replaced and tested independently [HLD §10.1].
- Decision: every pipeline implements one interface and returns one common structure
  [HLD §10.1, §4.3; SRS FR-35, IR-39].
- Reasons: interface, history and export work the same for every domain; pipelines are testable with
  recorded fixtures [HLD §10.1].
- Consequences: domain-specific detail must fit the payload section; schema changes need team
  agreement [HLD §10.1].

## ADR-07: Conversation context scoped per capture
- Status: Accepted [HLD §10.1]
- Context: follow-up answers must stay grounded; the context boundary is a required decision
  [HLD §10.1; Brief §4].
- Decision: one conversation per capture (or per comparison set), stored in local history and
  rebuilt from the result, image and earlier messages [HLD §10.1, §4.4].
- Reasons: prevents mixing facts across captures; keeps prompts small and cheap [HLD §10.1].
- Consequences: the assistant cannot answer questions spanning unrelated captures [HLD §10.1].
  SRS C-16 still asks for confirmation at SRS level — see [design.md](design.md) §Conflicts (CF-5).

## ADR-08: TensorFlow/Keras training with LiteRT deployment
- Status: Accepted [HLD §10.1]
- Context: custom models must run on mid-range phones [HLD §10.1].
- Decision: train and fine-tune in TensorFlow/Keras, quantize, export to TFLite (LiteRT) [HLD §10.1; AI/ML §7.6].
- Reasons: lowest conversion risk; mature mobile runtime with quantization support [HLD §10.1].
- Consequences: some newer architectures may be harder to use [HLD §10.1].

## ADR-09: Two-level OCR (on-device first, VLM escalation)
- Status: Accepted [AI/ML §4.3]
- Context: OCR must be fast and private for common cases but handle complex layouts and unsupported
  scripts [AI/ML §4.3].
- Decision: ML Kit Text Recognition v2 on-device; escalate to the Gemini Flash API (the only
  vision-language model used for OCR) when edge results are unreliable [AI/ML §4.3].
- Reasons: privacy and zero cost for the common path; cloud quality for hard cases [AI/ML §3.3, §4.3].
- Consequences: an escalation-rate metric must be tracked; hard cases depend on availability of the
  cloud model [AI/ML §5, §11].

## ADR-10: Products resolved barcode-first; no visual product index
- Status: Accepted [AI/ML §4.4, §4.6]
- Context: product lookup needs a deterministic, offline-tolerant path [SRS FR-45–48].
- Decision: deterministic barcode decoding then Open Food Facts / Open Library lookup with local
  caching; if the barcode does not resolve, label OCR + an Open Food Facts text search with a
  lower-confidence flag; visual embeddings are not used for product matching [AI/ML §4.4, §4.6].
- Reasons: deterministic and cheap; avoids storing a large visual product index on device [AI/ML §4.6].
- Consequences: unmatched packaging relies on OCR quality (see [risks.md](risks.md) R7).

## ADR-11: Wikidata as the knowledge graph for text entities
- Status: Accepted [AI/ML §8.4]
- Context: recognised text entities should link to verified structured knowledge [AI/ML §8.4].
- Decision: Wikidata is the primary knowledge graph; matching applies to text entities only, never
  image regions or visual objects; confidence thresholds gate knowledge cards; the source is always
  shown [AI/ML §8.4].
- Consequences: entity linking is only as good as OCR text; wrong-entity risk is bounded by the
  threshold (Precision@1 ≥ 85% target) [AI/ML §5].

## ADR-12: Pre-trained models first; fine-tune only where it pays
- Status: Accepted [AI/ML §7]
- Context: the team cannot train large models; accuracy must still be competitive [AI/ML §7].
- Decision: use pre-trained models and transfer learning; fine-tune selected components with the
  curated ~200-images-per-domain dataset; every fine-tuned model is versioned and benchmark-evaluated
  before inclusion [AI/ML §7.1–7.3; SRS FR-78 [E]; NFR-63].
- Consequences: less training work, but component performance depends on public-dataset fit.

## ADR-13: Defer automatic image-based handwriting classifier; keep FR-42 warning path wired
- Status: Accepted (SP02 Hotfix BUG-036)
- Context: SRS FR-42 (SHOULD) asks the system to detect handwritten input and inform the user that
  handwriting is not supported [SRS §3.5.3 FR-42; §2.5.3]. On-device OCR uses Google ML Kit Text
  Recognition v2 (`google_mlkit_text_recognition`), which does not expose a printed-vs-handwritten
  classification signal.
- Decision: wire the FR-42 warning path in `TextPipeline` (`UnifiedResult.warnings`) and
  `TextResultCard` (triggered via `OCRResult.isHandwritingDetected` or
  `ContextEnvelope.metadata['handwriting_detected']`), while deferring automatic image-based
  handwriting classification until a dedicated classifier or VLM escalation signal is evaluated in
  SP03/SP04.
- Reasons: avoids brittle heuristic false positives on printed text and keeps on-device OCR fast
  while satisfying the warning-display contract.
- Consequences: handwriting is not automatically detected by ML Kit alone; once a classifier or
  router signal sets `handwriting_detected`, the user sees the unsupported-handwriting notice without
  further UI or pipeline contract changes.
- Source: SRS §3.5.3 FR-42, §2.5.3; Issue #204 (BUG-036).

## Conflicts (decisions level)

- **CF-1** — ADR-02's context line records that the Brief excludes accounts/training while the SRS
  includes them; the SRS governs implementation until a scope ruling says otherwise [Brief §5;
  SRS §1.4.1; HLD §10.1]. Owner: Product Owner.
- **CF-5** — ADR-07 decides the conversation boundary per capture; SRS C-16 still lists the decision
  as open [SRS C-16; HLD ADR-07]. Owner: System Architect.

## Open Questions

- None beyond those inherited from CF-1/CF-5; new decisions (e.g. offer-provider choice, OI-03)
  become ADRs here when taken.
