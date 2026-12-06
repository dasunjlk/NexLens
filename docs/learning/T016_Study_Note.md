---
title: API Proxy Skeleton and Gemini Client — Study Note
task_id: T016
sprint: SP01
branch: Task/T016-api-proxy
owner: Varminsiva
status: review
version: 0.1
last_updated: 2026-11-30
related_docs: [api.md, design.md, decisions.md, security.md]
requirements: [SRS IR-34, SRS IR-47, HLD §6.4, HLD §7.3, HLD §7.6, ADR-03]
interfaces: [I5 (stateless cloud-model proxy boundary)]
---

# API Proxy Skeleton and Gemini Client

## 1. Purpose
- Provide a stateless FastAPI proxy skeleton so third-party API keys (`GEMINI_API_KEY`, `PLANTNET_API_KEY`) stay off the mobile client [HLD §7.6; ADR-03].
- Enforce Supabase bearer authentication, per-user rate limiting, HTTPS service URLs, and schema-validated async Gemini Flash calls [HLD §6.4, §7.3; SRS IR-34, IR-47].

## 2. Scope
- In scope:
  - Environment-backed `ProxySettings` (`backend/app/config/settings.py`) using `SecretStr` and HTTPS-only validation for `gemini_base_url` and `supabase_url`.
  - FastAPI app entrypoint (`backend/app/main.py`) with `GET /health` and authenticated, rate-limited `POST /v1/gemini/generate` (`backend/app/routers/`).
  - Supabase bearer token verification (`backend/app/services/auth.py`) and per-user sliding-window rate limiter (`backend/app/services/rate_limit.py`).
  - Async `GeminiClient` (`backend/app/services/gemini_client.py`) with bounded transient retries (`gemini_max_retries`, default `1`) and strict JSON response validation (`backend/app/schemas/proxy.py`).
  - Offline unit/endpoint tests (`backend/tests/test_api_proxy.py`, `backend/tests/test_gemini_client.py`) and `docs/api.md` / `docs/changelog.md` updates.
- Out of scope:
  - `/recognize` orchestration endpoint (T031), equation SymPy solver (T030), Pl@ntNet passthrough, and Cloud Run deployment/environments (T058).

## 3. Concepts and How It Works
- **Stateless proxy (ADR-03):** Prompts, images, bearer tokens, and API keys are never persisted or logged; structured errors return `ProxyErrorResponse` (`code`, `message`, `request_id`).
- **Auth & Rate Limit:** `POST /v1/gemini/generate` validates the Supabase bearer token via `auth.py` and enforces `rate_limit_requests_per_minute` (default `30`) per user via `SlidingWindowRateLimiter`.
- **Gemini Client:** Sends validated `GeminiGenerateRequest` payloads (text prompt + optional paired `image_base64`/`image_mime_type`) over `httpx.AsyncClient`, retries bounded transient failures, and validates upstream JSON output against the supplied schema.

## 4. Verification and Evidence
- `black --check .`, `ruff check .`, `mypy app tests`, and `pytest` (`72 passed`, `93%` coverage) verified in `Backend` CI (`Task/T016-api-proxy`). [Test]
