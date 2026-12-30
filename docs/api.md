# API and Integrations

There is **no project-managed application backend**. A thin stateless proxy holds third-party API
keys (Gemini, Pl@ntNet) and runs the SymPy solver; it stores no images [AI/ML §3.1; HLD §5.5, ADR-03].
Supabase is called directly by the app for authentication, consent records and training storage
[HLD §6; AI/ML §3.1].

## 1. Proxy endpoints

The proxy is contract-first: Pydantic schemas in `backend/app/schemas/` [project-structure §1;
AGENTS.md]. Exact paths, request/response schemas and error bodies are **TBD (owner: Backend
Lead)** and are fixed during T005/T007/T014 contract work (SP00–SP01) [Sprint Plan §3]. Planned
capabilities, derived only from scheduled tasks and the HLD:

| Capability | Purpose | Source | Endpoint |
|---|---|---|---|
| Recognize | Single endpoint wiring the router and registered pipelines | Sprint Plan T031 | `POST /v1/recognize` |
| Multi-image reasoning | Multi-image evidence consolidation | Sprint Plan T070 | TBD |
| Symbolic solve | SymPy step-by-step equation solving | HLD §5.5; AI/ML §5 | TBD |
| Cloud-model passthrough | Scrubbed image/text + task prompt → structured JSON | HLD §6.4 | `POST /v1/gemini/generate` (Supabase bearer token required; structured output validated against the supplied response schema) |
| Plant identification passthrough | Pl@ntNet species candidates | HLD §6.2 | TBD |

All proxy requests must carry a valid Supabase token; per-user request limits protect the cost
ceiling and free-tier quotas [HLD §7.3]. The current `SlidingWindowRateLimiter` is in-memory per
process (pruning idle user entries per window) and resets across Cloud Run cold starts or multiple
workers; distributed rate limiting is scheduled for SP04 T058. Both `/v1/gemini/generate` and
`/v1/recognize` enforce a configurable `max_image_base64_length` cap (default 6 MiB) [SRS FR-22,
IR-45; HLD §7.3], and the client omits `image_base64` on `deterministic_prefilter` requests unless
escalating to `vision_classifier` or `equation`.

The Gemini passthrough retries transient upstream timeouts, rate limits and server errors at most
once by default; `GEMINI_MAX_RETRIES` bounds retries. The proxy uses configured request timeouts,
does not log prompts, images, bearer tokens or API keys, and returns a structured proxy error
envelope for authentication, rate-limit and upstream failures [HLD §6.4, §7.3, §7.6; SRS IR-34,
IR-47].


### `POST /v1/recognize` (Task T031)

- **Request (`RecognizeRequest`)**: Accepts input payload/context and optional domain/routing parameters validated via Pydantic schemas in `backend/app/schemas/proxy.py`.
- **Orchestration**: Evaluates router strategies, applies `UncertaintyPolicy` fallback handling when confidence is below threshold, honors manual domain overrides when provided, and dispatches `RecognitionDomain.EQUATION` requests to `EquationPipeline` and `RecognitionDomain.PREPARED_FOOD` requests to `FoodPipeline` (both wired with `gemini_client`). For `PREPARED_FOOD`, `UnifiedResult.payload` includes `dish_name`, `ingredients`, `dietary_notes`, `recipe`, `is_estimate_only`, and `disclaimer`.
- **Response (`RecognizeResponse` / `UnifiedResult`)**: Returns structured recognition results or structured proxy error responses (`ProxyErrorResponse`).

## 2. External service interfaces

Purpose, protocol, limits, failure handling and licensing per integration [HLD §6]. Calls use TLS
[IR-43], REST with JSON bodies [IR-44], minimum-necessary data [IR-45; HLD §6.6], timeouts with one
retry then cache or fallback [HLD §6.1], and specific error statuses (unavailable, rate limited, no
result, invalid response) handled by the calling pipeline [IR-38].

| Service | Purpose | Request → Response | Limits and fallback | Source |
|---|---|---|---|---|
| Open Food Facts | Product records and nutrition for food barcodes | Barcode number → name, brand, ingredients, nutrition, images, quality flags [HLD §6.1] | 15 product reads/min/IP; 10 search requests/min/IP; custom User-Agent; offline served from ApiCache; unknown barcode → label-OCR fallback [provider docs; HLD §6.1; SRS FR-47–49]. Database ODbL 1.0, contents DBCL 1.0, images CC BY-SA 3.0; see [licence record](references/product-api-terms.md) [HLD §6.1; SRS NFR-95]. | SRS IR-31; HLD §6.1 |
| Open Library | Bibliographic records for ISBNs | ISBN → title, authors, publisher, date, cover [HLD §6.1] | 1 req/s unidentified; up to 3 req/s with identifying User-Agent and contact; cache responses, no bulk API use [provider docs; HLD §6.1]. Metadata and cover reuse rights must be checked against the provider licensing guidance and record/source; see [licence record](references/product-api-terms.md) [HLD §6.1; SRS NFR-95]. | SRS IR-32; HLD §6.1 |
| Pl@ntNet | Plant species candidates | Scrubbed image + organ hint → ranked species with confidence [HLD §6.2] | Daily free-tier limit checked in the proxy; offline → on-device result only [HLD §6.2] | SRS IR-33; HLD §6.2 |
| Gemini Flash API | Escalated recognition, unsupported-script translation, grounded answers | Scrubbed image/text + task prompt + grounded context → structured JSON validated against the response schema [HLD §6.4] | Free-tier rate limits; cascade enforces spending ceiling; offline → cascade disabled with notice [HLD §6.4] | SRS IR-34; HLD §6.4 |
| Offer enrichment | Prices and store links for recognised products | Product name/brand/barcode → offer list [HLD §6.3] | Provider **TBD (owner: Product Owner)** (OI-03); optional feature; cached offers shown offline [HLD §6.3] | SRS IR-35; HLD §6.3 |
| Supabase | Auth (sign-up/login/tokens), consent records, contributed images | SDK over HTTPS [HLD §6.5] | Free-plan limits TBD (OI-11); offline: existing session works, contributions queue [HLD §6.5] | SRS IR-55/56; HLD §6.5 |
| Wikidata | Knowledge-graph entity linking for text entities | Entity name → entity ID, description, categories, links [AI/ML §8.4] | Confidence threshold before display; source always shown [AI/ML §8.4] | AI/ML §8.4 |

Provider-published limits and licensing references are recorded separately from live reachability
results in [references/product-api-terms.md](references/product-api-terms.md) and the
[operations log](operations/README.md) [Sprint Plan §3 SP00; HLD OI-01; SRS C-21]. A successful
smoke check does not validate licensing or determine a provider's quota.

The product-provider limits and licence sources currently verified are recorded in
[references/product-api-terms.md](references/product-api-terms.md). Run the live, opt-in
reachability check from the development network using
`python3 backend/tests/smoke/smoke_test.py --region <development-region>`; its output captures
observed response headers but does not experimentally probe or infer a service quota.

## 3. Data contracts

Router output contract v1 (`RouterOutput`, `RouterCandidate`, `RouterStrategy` in
`backend/app/schemas/contracts.py` and `app/lib/domain/pipeline/contracts.dart`) defines ranked
candidate domains with calibrated confidence in `[0.0, 1.0]`, multi-label `selected_domains`
above `threshold`, and the `unresolved` + `general_description_fallback` uncertainty path
[SRS IR-40; HLD §3.6; T007].

Unified response schema (common JSON envelope for all five domains: domain, confidence, tier_used,
candidates, source tags, payload, overlays, warnings, actions) [HLD §4.3; SRS IR-39/40]. Cloud model
output is validated against this schema before use; a malformed answer is discarded and treated as a
failed call [HLD §9.2]. Exported JSON files use the fixed structure of DR-13 [SRS DR-13].

## 4. Authentication and keys

App holds only the public (anon) Supabase key; row-level security controls access; service-role key
stays server-side; third-party keys exist only on the proxy as Cloud Run secrets, never in the
repository or APK, rotatable if exposed [HLD §7.6; SRS NFR-22, NFR-75, IR-47]. Session tokens
refresh automatically and sign-out deactivates device tokens [SRS NFR-76].

## Open Questions

- Proxy endpoint paths and schemas — owner: Backend Lead (contract tasks T005/T007/T014/T031).
- Provider endpoint URLs, quotas and licence confirmations — owner: Backend Lead (T003/T004; C-21).
- Offer-enrichment provider selection or scope-drop — owner: Product Owner (OI-03).
- Supabase plan limits and hosting region — owner: DevOps Lead (OI-11).
