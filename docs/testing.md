# Test Strategy

| | |
|---|---|
| **Document** | Test Strategy |
| **Owner** | QA Lead |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | task.md, ml.md, design.md, specifications/srs-nexlens-v1.0.pdf |


Derived from SRS §6.5 (RTM) and §6.6 (Verification Methods), HLD §8.4–8.5 and §9 (verification
sections), and AGENTS.md quality rules.

## 1. Verification methods

Test (T) — pre-defined inputs, compare outputs and timings; Inspection (I) — checklist review of
code/config/docs/UI; Analysis (A) — measurement-based proof (accuracy, confusion, latency, cost,
threshold analysis, grounding); Demonstration (D) — end-to-end operation without detailed
measurement [SRS §6.6].

## 2. Levels

| Level | Scope | Gate / fixture rule | Source |
|---|---|---|---|
| Unit | Functions/components: barcode validation, routing, adapters, solver wrapper | Coverage gate ≥ 80% core logic from the first sprint (value to be confirmed, OI-18) | SRS §6.6; NFR-60; AGENTS.md |
| Integration | Each pipeline against the common interface using recorded fixtures; live-service checks separate from automation | Fixtures mandatory (no real services in CI) | SRS §6.6; FR-116; NFR-61 |
| System | Full flows on the test device cluster incl. the low-spec phone and degraded-service situations | Fault injection: timeouts, rate limits, malformed responses, airplane mode, thermal/battery simulation | SRS §6.6; HLD §9.2 |
| Acceptance | Per use case (UCS-01–12) against corresponding requirements; pass/fail stated in test cases | Release accepted only when all SHALL requirements of the release scope are Passed or accepted deviation, with no open critical defects | SRS §6.6 |

CI runs format (`dart format`), static analysis (`flutter analyze`), client unit/widget tests,
backend pytest, the coverage gate, I1–I7 contract tests against recorded fixtures, secret scanning
and dependency checks on every PR [HLD §8.4].

## 3. Traceability matrix (FR → test cases)

Feature-group rows reproduce the SRS RTM [SRS §6.5]. Test-case IDs follow the scheme `TC-###` and
are authored together with the requirements in version control [SRS §6.6]; authoring is sprint work,
so concrete IDs are **TBD (owner: QA Lead)** per row — the mapping below fixes suite and method so
cases can be filed directly.

| Feature group | Requirements | Use cases | Method | Suite | Test cases |
|---|---|---|---|---|---|
| Account authentication and profile | FR-01–08, NFR-19/22/26/29/76 | UCS-01 | T, I | Unit + system | TBD (owner: QA Lead) |
| Capture and preprocessing | FR-09–12, FR-17, IR-17–20 | UCS-02 | T, D | Unit + system demo | TBD |
| On-device perception and safety | FR-18–24, NFR-02/31 | UCS-02, UCS-04 | T, A | Unit + integration fixtures | TBD |
| Domain inference and routing | FR-25–29, FR-31–35, IR-40, NFR-03/16 | UCS-02, UCS-03 | T, A | Unit + analysis via eval harness | TBD |
| Multi-image and multi-label | FR-15, FR-30, FR-64, FR-83 | UCS-02, UCS-03 | T | Integration | TBD |
| Continuous video | FR-13/14, FR-88, NFR-10/11 | UCS-06 | T, D | System demo + thermal/battery fault injection | TBD |
| Document scanning | FR-16, FR-44 | UCS-07 | T | Unit (perspective correction) + integration | TBD |
| Text domain | FR-36–42 | UCS-07 | T | Integration | TBD |
| Multilingual text | FR-38, FR-43, FR-84, NFR-41 | UCS-07 | T | Integration | TBD |
| Packaged product | FR-45–48, FR-52/53, IR-31/32 | UCS-04 | T | Integration fixtures (OFF/Open Library) | TBD |
| Unknown barcode fallback | FR-49 | UCS-04 | T | Integration | TBD |
| Offer enrichment | FR-50, IR-35 | UCS-04 | T | Integration (optional feature) | TBD |
| Product comparison | FR-51, FR-103 | UCS-10 | T | Unit + widget | TBD |
| Prepared food | FR-54–58 | UCS-02 | T, I | Integration + human plausibility review | TBD |
| Flora and fauna | FR-59–63, IR-33 | UCS-02 | T, I | Integration + human review | TBD |
| Equation | FR-65–70 | UCS-08 | T | Unit (solver wrapper) + integration | TBD |
| Models, on-device inference, cascade | FR-71–78, NFR-13/17 | UCS-02 | T, A | Device benchmark + analysis | TBD |
| Grounded conversation | FR-79–82, FR-85 | UCS-05 | T, A | Grounded question set per domain [AI/ML §9] | TBD |
| Text to speech | FR-86, FR-89, FR-90 | UCS-07 | T, D | System demo | TBD |
| Result presentation and interface | FR-87, FR-91, IR-01–16 | UCS-02–10 | D, I | Widget tests + inspection | TBD |
| Local history | FR-92–97, FR-99/100 | UCS-09 | T | Unit + integration | TBD |
| Semantic search | FR-98, NFR-07 | UCS-09 | T | Unit (Recall@K) | TBD |
| Export | FR-101–105, IR-53 | UCS-09 | T | Unit + widget | TBD |
| Training contribution and consent | FR-106–112, NFR-25/28 | UCS-11 | T, I | Integration + inspection | TBD |
| Evaluation and logging | FR-113–118, NFR-61 | UCS-12 | A, T | Eval harness runs | TBD |
| External and communication interfaces | IR-27–38, IR-43–52 | UCS-02–04 | T, I | Contract tests (I1–I7) + inspection | TBD |
| Performance | NFR-01–15 | All | T | Device benchmarks at 95th percentile | TBD |
| Security and privacy | NFR-18–33, NFR-75–77 | All | T, I, A | Security tests + inspection + analysis | TBD |
| Usability and accessibility | NFR-34–44, IR-14 | All | D, T, I | SUS sessions (≥ 5 participants), accessibility scans | TBD |
| Reliability and availability | NFR-45–55 | All | T | Fault injection, crash-free rate | TBD |
| Maintainability and portability | NFR-56–70 | All | I, T, A | Inspection + dependency-boundary checks | TBD |
| Safety | NFR-71–74, NFR-78–86 | UCS-02/04/06 | I, T, D | Disclaimer inspection + prompt-injection suites | TBD |
| Database | DR-01–14 | — | T, I | Migration and atomicity tests | TBD |
| Internationalization | NFR-87–92 | — | T, I | Unicode/RTL checks | TBD |
| Legal and compliance | NFR-93–100 | All | I | Inspection | TBD |
| Reuse | NFR-101–106 | — | I, A | Inspection + analysis | TBD |

## 4. Coverage gates and quality gates

Automated testing with the coverage gate starts in the first sprint; initial goal 80% core-logic
coverage, to be validated [SRS NFR-60; AGENTS.md; HLD OI-18]. Requirement verification statuses:
Not Started / In Progress / Passed / Failed / Deferred (with reason); release acceptance requires
all release-scope SHALLs Passed or accepted deviation and no open critical defects [SRS §6.6].
Method per requirement type (recognition quality, grounded conversation, performance, security &
privacy, usability, reliability & fault injection, database & persistence) per [SRS §6.6].

## 5. Device matrix

TBD (owner: QA Lead) — must include at least one lower-specification handset so performance
measurements are meaningful [Brief §7 gate 6; HLD §8.1; OI-08]. Minimum supported Android version is
TBD [SRS C-09; NFR-66].

## Open Questions

- Confirm 80% coverage gate and usability targets [SRS C-14; OI-18] — owner: QA Lead.
- Device set and minimum Android version [OI-08/09; C-09] — owner: QA Lead.
- Concrete TC-### authoring plan per sprint — owner: QA Lead.
