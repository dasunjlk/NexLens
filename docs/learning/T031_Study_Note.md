---
title: T031 Recognize Endpoint (Router plus Pipelines) — Study Note
task_id: T031
sprint: SP02
branch: Task/T031-recognize-endpoint
owner: Varminsiva
status: done
version: 1.0
last_updated: 2026-12-20
related_docs: [../design.md, ../api.md, ../decisions.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-25, SRS FR-27, SRS FR-28, SRS FR-29, SRS FR-30, SRS FR-31, SRS IR-40]
interfaces: [I1, I2]
---

# T031 Recognize Endpoint (Router plus Pipelines)

## 1. Purpose
- Implements the single authenticated `POST /v1/recognize` proxy endpoint that orchestrates router strategy selection (`deterministic_prefilter` / `vision_classifier`), `UncertaintyPolicy` evaluation and `override_domain` manual overrides, and `PipelineRegistry` dispatch. [Doc] (docs/api.md; docs/design.md §4–§5)
- Consumed by the Flutter app recognition flow (**T032**, #45). [Doc] (docs/task.md)

## 2. Scope
- In scope:
  - `POST /v1/recognize` router (`backend/app/routers/recognize.py`, `backend/app/routers/__init__.py`). [Doc]
  - `RecognizeRequest` and `RecognizeResponse` schemas (`backend/app/schemas/proxy.py`). [Doc]
  - App-state wiring for `router_registry`, `pipeline_registry` (`EquationPipeline` with `gemini_client`), and `uncertainty_policy` (`backend/app/main.py`). [Doc]
  - Endpoint unit tests (`backend/tests/test_recognize_endpoint.py`) and API docs (`docs/api.md`). [Doc]
- Explicitly out of scope:
  - Server-side registration of food/flora-fauna pipelines (**T042**, **T043** in SP03) and per-request cost logging (**T045**). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Auth & rate limiting**: Enforces `require_authenticated_user` and `SlidingWindowRateLimiter` before routing. [Doc] (backend/app/routers/recognize.py)
- **Routing & uncertainty policy**: Uses `override_domain` via `policy.apply_manual_override(...)` when supplied; otherwise resolves `strategy_id` (defaulting to `deterministic_prefilter`, then `vision_classifier`), runs `router_registry.route_with(...)`, and evaluates `policy.evaluate(...)`. [Doc]
- **Pipeline dispatch**: On `RoutingAction.AUTO_DISPATCH`, executes registered pipelines for `selected_domains` via `pipeline_registry.execute(...)`, returning per-domain `results` and `errors`. [Doc]

## 4. Verification and Evidence
- Merged via **PR #152** (`Closes #44`) with CI green (`Backend (black, ruff, mypy, pytest)`, `CodeQL`, `Analyze (actions)`, `Detect changed areas`, `Secret scan (gitleaks)`). [Test]
- Unit tests in `backend/tests/test_recognize_endpoint.py` cover auto-dispatch (`equation`), low-confidence `ask_user`, manual domain override, and unknown `strategy_id` (`400`). [Test]
