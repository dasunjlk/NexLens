# Glossary

| | |
|---|---|
| **Document** | Glossary |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | product.md, design.md, ml.md |


Terms compiled from SRS Appendix A, HLD §1.3 and the Brief. First use of a bolded term in other
docs should match the definition here.

## Terms

| Term | Definition | Source |
|---|---|---|
| Ambiguous subject | An image with elements from several domains (e.g. menu = Text + Prepared Food; seeds pack = Flora + Product + Text) | SRS App. A |
| Calibrated confidence | Score reflecting how often the system is correct when giving it; comparable to a threshold | SRS App. A |
| Cost-aware model cascade | Starts with a lightweight on-device model; uses the heavy cloud model only if complexity, confidence difference or budget require it | SRS App. A; HLD §3.10 |
| Domain | One of the five recognition domains: Text, Packaged Product, Prepared Food, Flora & Fauna, Equation | SRS App. A |
| Domain router | Module providing ranked candidate domains with confidence scores, or "unresolved" below threshold | SRS App. A; HLD §1.3 |
| Edge-first hybrid approach | Processing happens on the device by default and escalates to cloud services per defined criteria | HLD §1.3 |
| Edge model / on-device inference | Model that runs on the user's device without any server | SRS App. A |
| Evaluation set / benchmark | Labelled image set with ground-truth domains, used to measure inference accuracy and compare strategies | SRS App. A; AI/ML §9 |
| Fine tuning | Adapting a pre-trained model to the domains using the curated training dataset (~200 images/domain) | SRS App. A; AI/ML §7.3 |
| General description fallback | Action taken when no domain reaches threshold; not a sixth domain | SRS App. A |
| Grounded conversation | Follow-up answers constrained to the captured image, its result and cited sources | SRS App. A; HLD §1.3 |
| Ground truth | The actual domain label per the labelling procedure | SRS App. A |
| Inference strategy | Approach for selecting the domain (vision-model classifier or deterministic pre-filter) | SRS App. A |
| Local history | Cached results and captures kept on the device | SRS App. A |
| Multi-label routing | Running several pipelines on one image belonging to several domains | SRS App. A |
| Offer enrichment | Display of external price/store information for identified products (informational only) | SRS App. A; SRS §1.4.1 |
| Perspective correction | Rectifying a document photo from detected corners (four-point transform, deskewing) | SRS App. A |
| Pipeline | Domain recognition pipeline with a shared interface (image in, structured result out), registered not hard-coded | SRS App. A; HLD §3.8 |
| Pluggable pipelines | Each domain implements the common interface and registers; adding/removing domains does not affect other parts | HLD §2.1 |
| PII scrubbing | On-device detection/removal of personal information (faces, IDs) before upload | HLD §1.3 |
| Quantization | Lowering model precision (INT8/INT4) to fit and run quickly on device | SRS App. A |
| Sensitive content filtering | On-device verification preventing sensitive material from leaving the device | SRS App. A |
| Stateless proxy | Lightweight backend forwarding API requests while securing keys and storing no user information | HLD §1.3 |
| Symbolic solver | Program solving equations precisely and mathematically (SymPy), not via language-model arithmetic | SRS App. A |
| Threshold | Lowest confidence at which a domain is selected automatically; below it the user is asked | SRS App. A |
| Training data contribution | Metadata-stripped, consented capture stored on Supabase for offline fine-tuning | SRS App. A |
| Uncertainty pathway | Path that asks the user rather than guessing due to low confidence | SRS App. A |
| Unified response schema | The common JSON structure used across all five domains | HLD §1.3, §4.3 |
| Unresolved result | Router output returned when no candidate matches the confidence threshold | SRS App. A |
| Vector index / semantic search | Numerical representations enabling meaning-based search over local history | SRS App. A |
| Contract-first (I1–I7) | Subsystems communicate only through defined interface contracts | HLD §2.1 |
| Fail soft | On external failure the app works with on-device data and states the limitation | HLD §2.1 |
| Prompt injection | Malicious text injected as a prompt causing model behaviour change | SRS App. A |
| Consent record | Supabase record of explicit training-data consent with timestamp and policy version | SRS App. A |
| Session token | Token representing user session state, stored locally, used to authenticate runs | SRS App. A |
| Developer mode | Mode allowing manual domain selection and diagnostic logging | SRS App. A |
| Supabase | Cloud backend platform: authentication, profiles, consent records, training data storage | SRS App. A |
| Kaggle | Offline cloud platform used to train/fine-tune/evaluate models | SRS App. A |
| RLS (Row-level security) | Fine-grained database access control based on Supabase user/role credentials | SRS App. A |

## Acronyms

| Acronym | Meaning | Source |
|---|---|---|
| ADR | Architecture Decision Record | HLD §1.3 |
| AES | Advanced Encryption Standard | SRS App. A |
| API | Application Programming Interface | SRS App. A |
| APK / AAB | Android application package formats | HLD §1.3 |
| CER / WER | Character / Word Error Rate | AI/ML §5 |
| CI / CD | Continuous Integration / Continuous Delivery | HLD §1.3 |
| ECE | Expected Calibration Error | AI/ML §5 |
| EAN / UPC / ISBN | Barcode standards (products / books) | HLD §1.3 |
| FR / NFR / IR / DR | Functional / Non-Functional / Interface / Data requirement | SRS §1.2 |
| HLD / SRS | High-Level Design / Software Requirements Specification | HLD §1.3 |
| INT8 / INT4 | 8-bit / 4-bit integer precision | SRS App. A |
| LLM / VLM | Large Language Model / Vision-Language Model | AI/ML §3.3 |
| mAP | mean Average Precision | AI/ML §5 |
| NMS | Non-Maximum Suppression | AI/ML §7.5 |
| OCR | Optical Character Recognition | SRS App. A |
| ODbL | Open Database License (Open Food Facts) | HLD §1.3 |
| PDPA | Personal Data Protection Act (Sri Lanka, No. 9 of 2022) | SRS App. A |
| PII | Personally Identifiable Information | SRS App. A |
| RAG | Retrieval-Augmented Generation | AI/ML §8 |
| RTM | Requirements Traceability Matrix | SRS §6.5 |
| SUS | System Usability Scale | SRS App. A |
| TLS | Transport Layer Security | HLD §1.3 |
| TTS | Text-to-Speech | HLD §1.3 |
| UCS | Use Case Specification | SRS §1.2 |
| UML | Unified Modeling Language | SRS App. A |
| WCAG | Web Content Accessibility Guidelines | SRS App. A |
| Wi-Fi queue | Deferring non-urgent uploads until Wi-Fi is available | SRS IR-52 |
