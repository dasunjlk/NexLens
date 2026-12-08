---
title: Common Pipeline Interface and Registry — Study Note
task_id: T014
sprint: SP01
branch: Task/T014-pipeline-interface
owner: Varminsiva
status: draft
version: 0.1
last_updated: 2026-11-29
related_docs: [design.md, api.md, specifications/interface-contracts.md]
requirements: [SRS IR-39, SRS IR-42, SRS NFR-61]
interfaces: [I1, I2, I3, I5, I6]
---

# Common Pipeline Interface and Registry

## 1. Purpose
- Finalize a shared input/result contract and registration/execution lifecycle so each
  recognition pipeline is called uniformly.
- The backend service and Flutter domain layer share the same domain names, confidence range,
  source attribution, and image/context input shape.
- Linked requirements: SRS IR-39 requires image/crops and context in, structured results with
  confidence and data source out; SRS IR-42 and NFR-61 require typed, tested contracts.

## 2. Scope
- In scope:
  - Pydantic backend schemas and Dart client models for pipeline input and unified results.
  - Pipeline metadata, domain/name registry lookup, duplicate prevention, health/capability
    metadata, and dynamic execution.
  - Unit tests for contract validation, registry routing and health handling.
- Explicitly out of scope:
  - Implementing recognition algorithms, routing policy, proxy endpoints, or external API clients.
  - Actual confidence calibration, threshold tuning, or health probes; calibration and routing
    remain later system work [SRS IR-40; docs/design.md §5.3].
  - Cloud sync, handwritten recognition, or additional recognition domains
    [docs/product.md §4.3].

## 3. Concepts and How It Works
- **Pipeline input:** one scene image reference or one or more crops plus a context envelope;
  invalid inputs without image evidence are rejected `[Doc]` ([contracts.py](../../backend/app/schemas/contracts.py),
  [contracts.dart](../../app/lib/domain/pipeline/contracts.dart)).
- **Unified result:** a resolved result contains a domain, confidence in `[0.0, 1.0]`, and source
  attribution; unresolved results may omit domain and source `[Doc]` (SRS IR-39; `UnifiedResult`).
- **Calibrated confidence:** the contract bounds confidence to `[0.0, 1.0]`; it does not claim to
  calibrate the value or prescribe a threshold `[Doc]` (SRS IR-39/40; docs/api.md §3).
- **Registry key:** each registration is indexed by the pair `(domain, pipeline name)`; a
  pipeline supporting several domains is indexed for each declared domain `[Inferred]`.
- **Execution:** the registry resolves the requested key, refuses an unavailable pipeline, invokes
  its common `recognize` method, and rejects a result for a different resolved domain `[Test]`.
- **Metadata:** declared capabilities and health state accompany the pipeline version; health
  metadata is descriptive and is not a live health check `[Inferred]`.
- **Wire envelope:** optional tier, candidates, overlays, warnings, and actions preserve the common
  response fields described in `docs/api.md` §3 `[Doc]`.

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes (confidence values, errors) |
|---|---|---|---|---|
| In | `PipelineInput` | Pydantic model / Dart class | Image reference or crop list, plus context | Empty image evidence is rejected |
| In | `ContextEnvelope` | Typed model / JSON object | Scene reference, crops, text/audio, quality score, metadata | Quality score is optional and bounded to `[0.0, 1.0]` |
| Out | `UnifiedResult` | Typed model / JSON object | Domain, payload, optional candidates/overlays/actions | Resolved result requires source attribution; confidence is bounded to `[0.0, 1.0]` |
| In | Registry lookup | Domain and pipeline name | Exact pair | Unknown pairs raise an explicit lookup error |
| Out | Pipeline execution | `UnifiedResult` | One result per invocation | Unavailable or domain-mismatched pipeline raises an explicit error |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| Shared typed models and explicit pipeline interface | Validates contracts on both client and API; one extension point | Client and backend models need parity tests | Existing Pydantic dependency and Dart SDK; no new runtime service | MODIFY |
| Registry keyed only by pipeline ID | Small lookup surface | Cannot select a pipeline by requested recognition domain | Low implementation cost; weak dispatch semantics | REPLACE |
| Domain/name registry with metadata and execution | Direct domain lookup, duplicate checks, visible capabilities/health | Health is declared metadata until a probe is implemented | In-memory lookup; no added package or network cost | ADD |

## 6. Decision
- **Chosen approach:** MODIFY the T005 contract draft and ADD a domain/name registry on backend and
  client.
- **Reason:** a single interface is required by SRS IR-39; pair-based lookup enables pipeline
  dispatch without hard-coding concrete pipeline classes in the router. Confidence bounds and
  source attribution are validated at the result boundary.
- **ADR:** no new ADR; this implements the pluggable pipeline decision in `docs/design.md` §1 and
  ADR-06.

## 7. Implementation Notes
- Dependencies: backend Pydantic v2 already listed in `backend/requirements.txt`; the client uses
  Dart core and Flutter test SDK already configured in `app/pubspec.yaml`.
- Configuration: the registry accepts declared capability names and health states; no threshold,
  key, or secret is introduced.
- The workspace has `app/` rather than `mobile/`; CI targets `app/**`, and the common client
  contract is in `app/lib/domain/pipeline/`.
- Key paths: [contracts.py](../../backend/app/schemas/contracts.py),
  [pipeline.py](../../backend/app/services/pipeline.py),
  [contracts.dart](../../app/lib/domain/pipeline/contracts.dart),
  [pipeline_registry.dart](../../app/lib/domain/pipeline/pipeline_registry.dart).
- Tests: [test_pipeline_registry.py](../../backend/tests/test_pipeline_registry.py) and
  [pipeline_registry_test.dart](../../app/test/domain/pipeline/pipeline_registry_test.dart).

## 8. Limits and Risks
- Contract validation guarantees confidence range, not probabilistic calibration; model/router
  owners must calibrate values before comparing them to a threshold `[Doc]` (SRS IR-40; AI/ML
  specification §4.5).
- Pipeline health is declared metadata, not a live readiness probe `[Inferred]`.
- Candidate, overlay, and action entries remain typed JSON maps because their domain-specific
  field-level contracts are not settled in the interface-contracts document `[Doc]`.
- The request contains image references/crops and does not persist image bytes; implementations
  must retain the project’s no-image-storage boundary [docs/design.md §1].
- Open risk: interface field-level approval remains with the other interface owners
  [docs/specifications/interface-contracts.md].

## 9. Verification and Evidence
- `black --check backend`: passed; `ruff check backend`: passed `[Test]`.
- `pytest backend`: 46 passed `[Test]`.
- Targeted mypy on the changed backend files: passed `[Test]`.
- Required full `mypy backend/app backend/tests`: one unrelated existing error remains at
  `scripts/sync_github_tasks.py:85` (missing type annotation for `tasks`) `[Test]`.
- Flutter tests cover matching wire fields, input validation, domain/name lookup, duplicate
  registration, execution, health rejection, and output-domain validation; Flutter analyzer/tests
  could not be run because Flutter and Dart are not installed or available on PATH `[Test]`.
- Remains unverified: calibration quality, live pipeline health, device performance, and approval
  of field-level contracts by interface owners.

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | yes | Common pipeline input/result representation; owners should confirm field-level agreement |
| design.md / api.md / ml.md / security.md / testing.md | no | Existing documentation files were not modified; this task adds only this study note |

## 11. Sources
1. Team Cyclops, `AGENTS.md`, repository rules, accessed 2026-11-29.
2. NexLens, `docs/specifications/interface-contracts.md`, SRS IR-39/42 and open field-level contract.
3. NexLens, `docs/api.md`, §3 Unified response schema.
4. NexLens, `docs/design.md`, §§1, 4 and 5.3; ADR-06.
5. NexLens, `docs/product.md`, §§3–4.3.
6. NexLens, `docs/testing.md`, §§2 and 4.
7. Pydantic, Pydantic v2 documentation, https://docs.pydantic.dev/latest/, accessed 2026-11-29.

## 12. Open Questions
- Who approves the field-level contract for each affected interface — owner: System Architect.
- What calibration method and operating threshold are selected — owner: AI Lead / System Architect.
- What source shape is required for unresolved results and domain-specific candidate payloads —
  owner: System Architect.
- Should health status later be backed by active probes — owner: Backend Lead / Mobile Dev Lead.
