# Risk Register

| | |
|---|---|
| **Document** | Risk Register |
| **Owner** | Project Manager |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | decisions.md, product.md, ml.md, security.md |


R1–R17 are stated by the HLD [HLD §10.2] with impact and mitigation as given there; likelihood
ratings and owners are initial assignments for review (likelihood values are the team's initial
estimates, to be confirmed at the first retrospective — the sources do not provide them).
S-entries come from [security.md](security.md) §6. Status: Open unless noted.

| ID | Risk | Likelihood | Impact | Mitigation | Owner | Status |
|---|---|---|---|---|---|---|
| R1 | Memory, heat and battery limits on low-end phones | Med | High | Quantized models, frame-rate limits, capability checks, early testing on the lower-spec device [HLD §10.2] | Mobile Dev Lead | Open |
| R2 | Large APK because of bundled models | Med | Med | Model size budget; verified first-run download if needed [HLD §10.2] | Mobile Dev Lead | Open |
| R3 | Router misclassifies multi-domain scenes | Med | High | Multi-label dispatch, tuned threshold, user prompt below it, labelled ambiguous test subset [HLD §10.2] | AI Lead | Open |
| R4 | Too little training data (~200 images/domain) | High | Med | Pre-trained backbones, augmentation, consented contributions, cloud escalation backup [HLD §10.2] | AI Lead | Open |
| R5 | OCR limited for some scripts | Med | Med | Cloud fallback; state supported languages in the interface [HLD §10.2] | AI Lead | Open |
| R6 | Cloud model gives wrong or invented details | Med | High | Schema validation, grounded prompts, uncertainty statements, deterministic solver for equations [HLD §10.2] | Backend Lead | Open |
| R7 | Rate limits, quota exhaustion or schema changes (Open Food Facts, Pl@ntNet, cloud model) | Med | Med | Caching, quota tracking in the proxy, fallback chain, response validation, version-pinned parsers [HLD §10.2] | Backend Lead | Open |
| R8 | Free-tier limits or terms change (Supabase, Cloud Run, cloud model) | Low–Med | High | Record limits at feasibility gate 1, budget alerts, activity to avoid project pausing, paid-plan fallback agreed with the department [HLD §10.2] | DevOps Lead | Open |
| R9 | API reachability from the development region | Med | Med | Verify every API early (gate 1); decide scope changes if one fails [HLD §10.2] | Backend Lead | Open |
| R10 | Offer provider unavailable or unsuitable | Med | Low | Treat offers as optional; confirm provider early or drop via scope decision [HLD §10.2] | Product Owner | Open |
| R11 | Cloud spending exceeds budget during evaluation runs | Med | High | Spending ceiling with an owner, cached results and recorded fixtures, per-user limits [HLD §10.2] | Project Manager | Open |
| R12 | Personal data reaches a third party | Low | High | On-device scrubbing, upload gate, minimal payloads, no content in logs [HLD §10.2] | Security Lead | Open |
| R13 | Consent or ethics requirements not met for the dataset | Low | High | Check institutional requirements and record consent before collection (gate 5) [HLD §10.2] | Compliance Officer | Open |
| R14 | Cloud provider's data-use terms conflict with the privacy notice | Low | Med | Read terms before evaluation; state them in the notice [HLD §10.2] | Security Lead | Open |
| R15 | Flutter plugin gaps or breakage (inference, OpenCV, vector search) | Med | Med | Prototype each plugin early; keep platform code behind replaceable interfaces [HLD §10.2] | Mobile Dev Lead | Open |
| R16 | Interface mismatch between members' modules (I1–I7) | Med | Med | Agree contracts first; contract tests in CI from the first sprint [HLD §10.2] | System Architect | Open |
| R17 | Labelling disagreement on ambiguous images | Med | Med | Written labelling protocol before annotation, two annotators, agreement reported [HLD §10.2] | AI Lead | Open |

## Requirement-level issues carried from the SRS

The SRS Issues List (Appendix C) tracks missing values and decisions to confirm (C-09 … C-23); they
are mirrored in the relevant docs' Open Questions sections rather than duplicated here [SRS App. C].

## Open Questions

- Confirm likelihood ratings and add residual-risk acceptance at the first retrospective — owner: Project Manager.
- Gate statuses feeding this register (cost ceiling, ethics, device set) — see [product.md](product.md) §7.
