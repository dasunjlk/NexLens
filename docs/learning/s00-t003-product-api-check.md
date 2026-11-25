---
title: Product API Smoke Checks (Open Food Facts, Open Library) — Study Note
task_id: T003
sprint: SP00
branch: Task/T003-product-api-check
owner: Pawani
status: approved
version: 0.2
last_updated: 2026-11-24
related_docs: [api.md, operations/README.md, references/product-api-terms.md]
requirements: [IR-31, IR-32, FR-47, FR-48, FR-49, NFR-95, C-21]
interfaces: [none]
---

# Product API Smoke Checks (Open Food Facts, Open Library)

## 1. Purpose
- Establishes live reachability, fair-use rate limits, and licensing compliance requirements for Open Food Facts and Open Library [HLD §6.1; SRS IR-31/32].
- Sits in the external service integration layer of the Product Recognition lane, serving barcode and ISBN lookups before on-device/cloud fallback.
- Linked to requirements IR-31 (Open Food Facts integration), IR-32 (Open Library integration), FR-47–49 (Product data display), NFR-95 (license compliance), and C-21 (rate-limit compliance).

## 2. Scope
- In scope for this task:
  - Opt-in developer smoke test script (`backend/tests/smoke/smoke_test.py`) probing Open Food Facts and Open Library endpoints.
  - Offline mocked test suite (`backend/tests/smoke/test_smoke_test.py`) ensuring zero live network calls in automated CI.
  - Verification of published rate limits and licensing terms, documented in `docs/references/product-api-terms.md`.
  - Operational reachability artifact recorded in `docs/operations/product-api-smoke-2026-11-23.json`.
- Explicitly out of scope:
  - Custom training or full backend proxy implementation (deferred to T016/SP01) [AGENTS.md].
  - Automated continuous live-service probing in CI (prohibited by test strategy) [Test Strategy §2].
  - Paid/commercial offer comparison APIs (explicitly out of scope) [AGENTS.md].

## 3. Concepts and How It Works
- **Smoke test**: Sends a single, read-only HTTP request to each provider to verify reachability, response parsing (JSON), and extraction of rate-limit headers without stress testing [Doc].
- **Fair-use rate limits**:
  - Open Food Facts: 15 product reads/min/IP, 10 search requests/min/IP [Doc].
  - Open Library: 1 req/s unidentified, up to 3 req/s with identifying User-Agent and contact info [Doc].
- **Licensing & attribution**:
  - Open Food Facts: Database under ODbL 1.0, contents under DBCL 1.0, images under CC BY-SA 3.0 [Doc].
  - Open Library: Metadata and covers vary by work/edition; must check provider guidance per source [Doc].
- Tagged claims:
  - Open Food Facts recommends v3 API for new integrations; v2 is deprecated [Doc].
  - Reachability check returns HTTP 200 with valid JSON for both services on dev workstation [Test].
  - No rate-limit headers (`Retry-After`, `X-RateLimit-*`) are emitted during normal single-request reads [Test].

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes (confidence values, errors) |
|---|---|---|---|---|
| In | `--region` / `NEXLENS_DEV_REGION` | CLI flag / String | Descriptive | Labels development egress region in report |
| In | `NEXLENS_SMOKE_CONTACT` | Env var / String | Email address | Injected into User-Agent header per provider policy |
| In | Mock responses | JSON fixtures / Mocks | Fixtures in pytest | Used by `test_smoke_test.py` for offline testing |
| Out | Smoke report | JSON (`docs/operations/*.json`) | ~1-2 KB | Contains reachability status, latency, headers, timestamp |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A: Live automated ping in CI | Real-time failure detection | Flaky CI, violates rate-limits, fails in offline runners | Free; adds network latency; risks IP bans | REJECT [Test] |
| B: Opt-in local smoke script + mocked unit tests | Zero CI network egress, reproducible, conforms to team testing rules | Requires manual execution for egress validation | Free; 0 latency in CI; compliant with provider terms | KEEP [Doc] |
| C: Active load/rate-limit boundary probing | Discovers exact undocumented thresholds | Risks provider IP block and violates fair use policy | Violates Open Food Facts / Open Library terms of service | REJECT [Doc] |

## 6. Decision
- **Chosen approach:** KEEP — Option B (Opt-in local CLI smoke tool with fully mocked offline pytest test suite).
- **Reason:** Aligns with project testing philosophy (CI must not make external network calls) and provider usage agreements (fair use, identifying headers, no stress testing).
- **ADR:** Documented in `docs/api.md` and `docs/references/product-api-terms.md`.

## 7. Implementation Notes
- Dependencies: `requests==2.34.2` pinned in `backend/requirements.txt` for the smoke check.
- Configuration: Custom User-Agent header formatting `NexLens-SmokeCheck/1.0 (<contact>)` configured in `smoke_test.py`.
- Key code paths:
  - `backend/tests/smoke/smoke_test.py`: Standalone CLI execution for opt-in reachability check.
  - `backend/tests/smoke/test_smoke_test.py`: Pytest suite exercising URL construction, header extraction, parsing, and error simulation.
  - `docs/references/product-api-terms.md`: Detailed legal terms and fair-use guidance.
  - `docs/operations/product-api-smoke-2026-11-23.json`: Executed baseline report.

## 8. Limits and Risks
- Failure modes: If provider returns 429/503 or network drops, pipeline must fallback to on-device label OCR (FR-48/49).
- Privacy: No user images or personal identifiers sent; only barcode numbers and ISBNs [security.md].
- Risks: Open Library cover licensing varies by edition (R9 / legal risk); attribution required for Open Food Facts images (ODbL/CC BY-SA).

## 9. Verification and Evidence
- Unit test verification: 5 pytest unit tests pass offline in `backend/tests/smoke/test_smoke_test.py` (0.23s runtime).
- Live execution evidence: `docs/operations/product-api-smoke-2026-11-23.json` recorded HTTP 200 for both providers on 2026-11-23.
- What remains unverified: Cloud Run proxy deployment egress reachability (deferred to T016).

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | None (internal proxy integration) |
| design.md / api.md / ml.md / security.md / testing.md | yes | `docs/api.md` updated with limits and terms; `docs/operations/README.md` updated |

## 11. Sources
1. Open Food Facts, API Documentation and Limits, https://openfoodfacts.github.io/openfoodfacts-server/api/, accessed 2026-11-23.
2. Open Data Commons, Open Database License (ODbL) 1.0, https://opendatacommons.org/licenses/odbl/1.0/, accessed 2026-11-23.
3. Open Data Commons, Database Contents License (DBCL) 1.0, https://opendatacommons.org/licenses/dbcl/1.0/, accessed 2026-11-23.
4. Creative Commons, CC BY-SA 3.0 Deed, https://creativecommons.org/licenses/by-sa/3.0/deed.en, accessed 2026-11-23.
5. Internet Archive, Open Library Developer API and Rate Limits, https://openlibrary.org/developers/api, accessed 2026-11-23.
6. Internet Archive, Open Library Licensing, https://openlibrary.org/developers/licensing, accessed 2026-11-23.

## 12. Open Questions
- License confirmation for Open Library book covers and catalog metadata — owner: Backend Lead (OI-01; T003/T004).
