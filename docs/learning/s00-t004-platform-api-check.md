---
title: Platform API Smoke Tests — Study Note
task_id: T004
sprint: SP00
branch: Task/T004-platform-api-check
owner: Varminsiva
status: approved
version: 0.2
last_updated: 2026-11-24
related_docs: [design.md, api.md, security.md]
requirements: [SRS IR-33, SRS IR-34, SRS IR-55, SRS IR-56, SRS NFR-22]
interfaces: [I1, I2, I3]
---

# Platform API Smoke Tests

## 1. Purpose
- Verify optional reachability and environment configuration for Pl@ntNet, Gemini,
  Supabase, and the backend hosting target.
- Provide a safe diagnostic that does not fail offline or in CI when credentials are absent.
- Linked requirements: external platform interfaces and secret-handling policy.

## 2. Scope
- In scope:
  - Environment-variable detection for platform credentials and backend URLs.
  - Reachability, HTTP status, JSON validity, elapsed time, and limit-header reporting.
  - Mocked tests for configured/unconfigured providers and provider failures.
- Explicitly out of scope:
  - Storing secrets or API keys in source control.
  - Deploying or provisioning Pl@ntNet, Gemini, Supabase, or hosting.
  - Recording personal data or capture images.

## 3. Concepts and How It Works
- **Configured state:** a provider is configured only when its required environment variables
  are present `[Test]`.
- **Pl@ntNet:** uses `PLANTNET_API_KEY` and checks the projects endpoint `[Doc]`.
- **Gemini:** uses `GEMINI_API_KEY` and checks the models endpoint `[Doc]`.
- **Supabase:** requires `SUPABASE_URL` and `SUPABASE_ANON_KEY` and checks `/rest/v1/` `[Doc]`.
- **Hosting:** requires `BACKEND_BASE_URL` and checks `/health` `[Inferred]`.
- HTTP 401/403 indicate authentication or authorization failure; 429 indicates rate limiting.

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | `PLANTNET_API_KEY` | environment string | secret; optional | No value is printed or stored |
| In | `GEMINI_API_KEY` | environment string | secret; optional | No value is printed or stored |
| In | `SUPABASE_URL` | HTTPS environment string | optional | Combined with `/rest/v1/` |
| In | `SUPABASE_ANON_KEY` | environment string | public app key; optional | Never treated as a service-role secret |
| In | `BACKEND_BASE_URL` | HTTPS environment string | optional | Combined with `/health` |
| Out | smoke report | JSON | one row per provider | Includes status, reachability, elapsed time, and limit headers |

## 5. Options Considered
| Option | Pros | Cons | Cost / licence | Verdict |
|---|---|---|---|---|
| Environment-only configuration | No secrets in source; easy CI | Live checks skip until configured | None | ADD |
| Live calls in CI | Tests real reachability | Network-dependent and exposes rate limits | Provider quotas apply | REPLACE |
| Mocked tests plus optional live smoke | Deterministic automation; useful operators' check | Live status can vary | None for mocks | ADD |

## 6. Decision
- **Chosen approach:** ADD an environment-aware smoke script and mocked contract tests.
- **Reason:** T004 must verify platform reachability without making secrets mandatory or
  introducing network-dependent CI failures `[Doc]`.
- **ADR:** N/A — no architecture change; this implements the existing external-service boundary.

## 7. Implementation Notes
- Dependency: Python standard library; no third-party HTTP client required.
- Configuration: provider variables are read only from the process environment.
- Keys are never included in JSON report fields.
- The script always exits successfully for unconfigured or unreachable providers.
- Key code: `scripts/platform_api_smoke.py`.
- Tests: `backend/tests/test_platform_api_smoke.py`.

## 8. Limits and Risks
- Reachability may vary by development region and provider availability `[Inferred]`.
- 401/403 and 429 responses are reported but do not fail the script.
- Timeout and connection exceptions are reported as unreachable.
- API keys remain on the proxy for production use; the smoke script only reads them for a direct
  reachability check `[Doc]`.
- No image, text, or personal data is sent.
- Open risks: exact free-tier quotas and hosting URL are not guaranteed and must be recorded in
  operations data.

## 9. Verification and Evidence
- Unit tests mock 200, 401, 403, 429, timeout, configured, and unconfigured states `[Test]`.
- Remaining verification: live provider checks with credentials and approved development-region
  network access.
- Live results should be recorded without secrets in `docs/operations/`.

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | No pipeline interface contract changed |
| design.md / api.md / ml.md / security.md / testing.md | no | Existing provider and secret boundaries remain unchanged |

## 11. Sources
1. Team Cyclops, `AGENTS.md`, repository rulebook, accessed 2026-11-24.
2. NexLens, `docs/api.md`, external service interfaces.
3. NexLens, `docs/security.md`, secrets and transport boundaries.
4. NexLens, `docs/task.md`, T004 platform API smoke tests.
5. Pl@ntNet API, https://my-api.plantnet.org/, accessed 2026-11-24.
6. Google Gemini API, https://ai.google.dev/gemini-api/docs, accessed 2026-11-24.
7. Supabase API docs, https://supabase.com/docs/guides/api, accessed 2026-11-24.

## 12. Open Questions
- Final free-tier quotas and rate-limit values — owner: Backend Lead.
- Hosting provider and fixed health-check route — owner: DevOps Lead.
- Development-region allowlists — owner: DevOps Lead.
