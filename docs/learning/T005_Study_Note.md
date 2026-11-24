---
title: Contract Draft v0 — Study Note
task_id: T005
sprint: SP00
branch: Task/T005-contract-draft
owner: Varminsiva
status: approved
version: 0.2
last_updated: 2026-11-24
related_docs: [design.md, api.md, specifications/interface-contracts.md]
requirements: [SRS IR-39, SRS IR-40, SRS IR-41, SRS IR-42]
interfaces: [I1, I2, I3, I4, I5, I6]
---

# Contract Draft v0

## 1. Purpose
- Define typed, serializable backend contracts for capture context, recognition results,
  routing, and grounded conversation.
- Establish the common pipeline interface before pipeline implementations land.
- Linked requirements are SRS IR-39–IR-42 and the NexLens API and interface design records.

## 2. Scope
- In scope:
  - Pydantic v2 schemas for I1–I3 inputs and the common unified result.
  - Ranked router candidates, threshold fallback, and unresolved state.
  - Conversation request/response contracts grounded in a stored result.
  - Abstract pipeline metadata and registration contract.
- Explicitly out of scope:
  - External API clients and proxy endpoints.
  - Product, OCR, equation, food, or flora pipeline implementations.
  - Final endpoint paths, authentication, or threshold tuning.

## 3. Concepts and How It Works
- **Pydantic schema:** validates fields and serializes contracts to and from JSON `[Doc]`.
- **Calibrated confidence:** a float in `[0.0, 1.0]`; no interpretation is added beyond the
  configurable router threshold `[Doc]`.
- **Unresolved result:** no domain is assigned when no candidate meets the threshold `[Doc]`.
- **Pipeline interface:** a pipeline receives `PipelineInput` and returns `UnifiedResult`;
  metadata identifies its ID, supported domains, and version `[Doc]`.

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `ContextEnvelope` | Pydantic JSON model | Scene/crops/text/audio optional | Quality score in `[0.0, 1.0]` |
| In | `PipelineInput` | Pydantic JSON model | Image/crops plus context | Used by every pipeline |
| Out | `UnifiedResult` | Pydantic JSON model | One domain or unresolved | Confidence in `[0.0, 1.0]` |
| Out | `RouterOutput` | Pydantic JSON model | Ranked candidates | Unresolved below threshold |
| In | `ConversationRequest` | Pydantic JSON model | Stored result, image, question | Grounding inputs |
| Out | `ConversationResponse` | Pydantic JSON model | Answer and uncertainty | Grounded answer contract |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| Pydantic v2 models | Runtime validation and JSON round trips | Dependency required | MIT licence; low runtime cost | ADD |
| ABC pipeline interface | Explicit abstract contract | Concrete implementations provide methods | Standard library | ADD |
| `typing.Protocol` interface | Structural typing | Less explicit registration lifecycle | Standard library | REPLACE |

## 6. Decision
- **Chosen approach:** ADD Pydantic v2 schemas and an `abc.ABC` pipeline contract.
- **Reason:** the repository requires typed Pydantic schemas and T005 precedes pipeline
  implementations; the contract gives later tasks one stable interface `[Doc]`.
- **ADR:** N/A — this draft implements existing ADR-06 rather than changing architecture.

## 7. Implementation Notes
- Dependency: Pydantic v2; version constraint `pydantic>=2.0,<3.0`.
- Configuration: router threshold is supplied per `RouterOutput`; no global threshold is invented.
- Secrets: none.
- Key code: `backend/app/schemas/contracts.py` and `backend/app/services/pipeline.py`.
- Contract tests: `backend/tests/test_contract_draft.py`.

## 8. Limits and Risks
- Schemas do not yet cover final proxy authentication or endpoint error bodies.
- Confidence calibration is not implemented; values remain contract-level until router work.
- Malformed or out-of-range JSON is rejected by Pydantic.
- Privacy: only image references and optional context are modeled; no image storage or personal
  data capture is introduced.
- Open risks: threshold tuning and field-level I1–I7 approval remain TBD.

## 9. Verification and Evidence
- Fixture and unit tests cover JSON round trips, confidence bounds, unresolved routing,
  conversation contracts, and dummy pipeline conformance `[Test]`.
- Live provider checks are outside this contract task.
- Remaining verification: repository CI and downstream I1–I7 owner review.

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | yes | System Architect and interface owners must approve field contracts |
| design.md / api.md / ml.md / security.md / testing.md | no | Existing architecture remains unchanged by T005 |

## 11. Sources
1. Team Cyclops, `AGENTS.md`, repository rulebook, accessed 2026-11-24.
2. NexLens, `docs/specifications/interface-contracts.md`, repository file.
3. NexLens, `docs/design.md`, sections 3–5.
4. NexLens, `docs/api.md`, section 3.
5. Pydantic, official Pydantic V2 documentation, https://docs.pydantic.dev/latest/, accessed 2026-11-24.

## 12. Open Questions
- Confidence threshold value and calibration method — owner: AI Lead / System Architect.
- Final field-level I1–I7 contract approval — owner: System Architect.
- Proxy endpoint request and error shapes — owner: Backend Lead.
