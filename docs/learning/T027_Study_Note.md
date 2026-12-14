---
title: T027 Product Cache, Offline and Failure Handling — Study Note
task_id: T027
sprint: SP02
branch: Task/T027-product-cache
owner: Pawani
status: review
version: 0.1
last_updated: 2026-12-14
related_docs: [../task.md, ../api.md, ../design.md, ../decisions.md, ../testing.md, T013_Study_Note.md, T026_Study_Note.md]
requirements: [SRS FR-45–48, SRS IR-31, SRS IR-32, HLD §6.1]
interfaces: [none]
---

# T027 Product Cache, Offline and Failure Handling

## 1. Purpose

- T027 makes repeated Open Food Facts and Open Library lookups resilient to expired data,
  connectivity failures, provider rate limits, and server errors. [Doc] (`docs/task.md`, T027;
  `docs/api.md`, §2)
- The cache sits between the existing product/publication providers and HTTP clients, using the
  local Drift `ApiCaches` table rather than adding another persistence layer. [Implementation]
  (`app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`;
  `app/lib/data/local/tables.dart`)
- This extends T026's barcode-first lookup flow and reuses the database delivered by T013.
  [Doc] (`docs/task.md`, T013, T026, T027; `docs/decisions.md`, ADR-10)

## 2. Scope

### In scope

- Read and write provider responses in the existing `ApiCaches` table. [Implementation]
  (`app/lib/data/local/app_database.dart`)
- Use a 7-day product cache lifetime and a 30-day publication cache lifetime. [Implementation]
  (`app/lib/features/product/lookup/utils/cache_policy.dart`)
- Return valid cached data before contacting a provider; fetch and persist a response when the
  cache is missing or expired; fall back to expired data after a failed request. [Implementation]
  (`app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`)
- Convert network, timeout, rate-limit, server, invalid-response, and no-cache outcomes into
  structured lookup failures. [Implementation]
  (`app/lib/features/product/lookup/models/lookup_failure.dart`)
- Route default product and publication providers through the cached repository when constructing
  `LookupPipeline`. [Implementation]
  (`app/lib/features/product/lookup/services/lookup_pipeline.dart`)

### Explicitly out of scope

- Creating another database or cache table; T013 already defines `ApiCaches`. [Doc]
  (`docs/learning/T013_Study_Note.md`, §3)
- Offline request queues or new offline UI states; those are scheduled under T067 and T075.
  [Doc] (`docs/task.md`, T067, T075)
- Offer enrichment, which is handled by later product tasks. [Doc] (`docs/task.md`, T028, T040)
- Automatic retries, circuit breaking, or proactive client-side quota throttling. The T027
  implementation classifies HTTP 429 responses but does not implement these mechanisms.
  [Implementation] (`app/lib/features/product/lookup/clients/open_food_facts.dart`;
  `app/lib/features/product/lookup/clients/open_library.dart`; `docs/task.md`, T082)

## 3. Concepts and How It Works

### Cache freshness

- A cached record is fresh only when `expiresAt` is strictly later than the current time. A record
  expiring at or before now is expired and is eligible only as a stale fallback. [Implementation]
  (`app/lib/features/product/lookup/services/lookup_service.dart`)
- The cache stores the provider's JSON response and the identifier, provider name, and expiry in
  the existing Drift table. [Implementation] (`app/lib/data/local/tables.dart`;
  `app/lib/features/product/lookup/services/lookup_service.dart`)

### Lookup sequence

1. `LookupPipeline` routes ISBNs to the publication provider and other barcodes to the product
   provider; its default providers receive the injected cached repository. [Implementation]
   (`app/lib/features/product/lookup/services/lookup_pipeline.dart`)
2. The provider asks `CachedLookupRepository` to resolve the identifier for its provider.
   [Implementation] (`app/lib/features/product/lookup/providers/product_lookup_provider.dart`;
   `app/lib/features/product/lookup/providers/publication_lookup_provider.dart`)
3. The repository checks the cache. A matching, unexpired response is decoded into the existing
   `FoodProduct` or `BookInfo` model and returned without an HTTP request. [Implementation]
   (`app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`)
4. If there is no usable fresh entry, the repository calls the appropriate existing HTTP client.
   Successful JSON is decoded and saved with the provider-specific expiry. [Implementation]
   (`app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`;
   `app/lib/features/product/lookup/utils/cache_policy.dart`)
5. If the request fails or returns no record, the repository checks for an expired response. A
   decodable stale response is returned; otherwise the repository returns a structured failure.
   [Implementation] (`app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`)

### Failure classification

- `SocketException` and `http.ClientException` map to `offline`; `TimeoutException` maps to
  `timeout`; HTTP 429 maps to `rateLimited`; HTTP 500 and above map to `serverError`. [Implementation]
  (`app/lib/features/product/lookup/clients/open_food_facts.dart`;
  `app/lib/features/product/lookup/clients/open_library.dart`)
- Invalid JSON or an invalid response shape maps to `unknown`. A missing record or an unavailable
  cache fallback maps to `cacheMiss`. [Implementation]
  (`app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`)

## 4. Inputs and Outputs

| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Identifier | Barcode or ISBN `String` | Provider-specific | Used as `cacheKey` and passed to the selected provider. [Implementation] |
| In | Provider | `open_food_facts` or `open_library` | Two supported providers | Selects the HTTP client, response decoder, and cache duration. [Implementation] |
| In | API response | JSON object | Provider-defined | Stored as `responseJson` after successful decoding. [Implementation] |
| Out | Lookup data | `FoodProduct` or `BookInfo` | Nullable model fields | Used to construct the normal `LookupResult`. [Implementation] |
| Out | Cache metadata | `CachedLookupResult` | `isCached`, `isStale` flags | Distinguishes fresh API data, cached data, and stale fallback for repository callers. [Implementation] |
| Out | Failure | `LookupFailure` | Six failure types | Returned by the repository when no usable response is available. [Implementation] |

## 5. Options Considered

| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A: Store API JSON in the existing Drift `ApiCaches` table and coordinate in a repository/service | Reuses the existing encrypted local database; keeps cache policy out of HTTP clients; supports fresh and stale reads. [Implementation] | Requires the pipeline caller to inject a repository backed by `AppDatabase`; cache identifiers are not provider-composite. [Implementation] | Avoids an additional persistence dependency; no measured latency or cost comparison was run. [Inferred] | Selected; aligns with the existing schema and barcode-first offline-tolerant direction. [Doc] (`docs/design.md`, §5.1; `docs/decisions.md`, ADR-10) |
| B: Put caching in each HTTP client or add a new cache table | Could make each client appear self-contained. [Inferred] | Duplicates policy and persistence logic, or duplicates the database structure already available for caches. [Inferred] | No measured comparison. [Inferred] | Rejected in favor of one repository/service using `ApiCaches`. [Implementation] |

## 6. Decision

- **Chosen approach:** ADD — a repository/service layer over the existing local API cache.
- **Reason:** The existing cache table supports local API-response persistence; provider-specific TTL,
  stale fallback, and failure mapping can be centralized without coupling cache policy to the HTTP
  clients. [Implementation] (`app/lib/data/local/tables.dart`;
  `app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`)
- **ADR:** Follows [ADR-10](../decisions.md#adr-10-products-resolved-barcode-first-no-visual-product-index),
  which specifies barcode-first product/publication lookup with local caching. [Doc]

## 7. Implementation Notes

### Key code paths

- [ApiCaches table](../../app/lib/data/local/tables.dart) and [database helpers](../../app/lib/data/local/app_database.dart):
  existing cache schema, key lookup, upsert, and expiry cleanup.
- [Lookup service](../../app/lib/features/product/lookup/services/lookup_service.dart):
  reads, checks, decodes, saves, and cleans cached responses.
- [Cache policy](../../app/lib/features/product/lookup/utils/cache_policy.dart):
  product and publication TTLs.
- [Cached lookup repository](../../app/lib/features/product/lookup/repositories/cached_lookup_repository.dart):
  cache-first coordination, API selection, response parsing, stale fallback, and failure outcome.
- [Failure model](../../app/lib/features/product/lookup/models/lookup_failure.dart):
  structured failure enum and details.
- [Open Food Facts client](../../app/lib/features/product/lookup/clients/open_food_facts.dart)
  and [Open Library client](../../app/lib/features/product/lookup/clients/open_library.dart):
  provider requests and HTTP/JSON response handling; cache storage remains outside the clients.
- [Pipeline](../../app/lib/features/product/lookup/services/lookup_pipeline.dart) and
  [providers](../../app/lib/features/product/lookup/providers/):
  inject and use the cache repository in the default lookup flow.
- [Pipeline tests](../../app/test/features/lookup/lookup_pipeline_test.dart):
  cache hit, miss, update, and stale fallback integration cases.

### Dependency injection and data ownership

- A caller constructing `LookupPipeline` with its default providers must inject
  `CachedLookupRepository`; the repository in turn uses the existing `AppDatabase`. [Implementation]
- Tests may supply custom `LookupProvider` implementations instead of the default cached providers.
  [Implementation] (`app/lib/features/product/lookup/services/lookup_pipeline.dart`)
- The pipeline's `LookupProvider` contract still returns `LookupResult?`. The adapter maps a
  repository outcome without data to `null`; callers that need the precise failure type must use
  the repository outcome rather than relying on the current pipeline result. [Implementation]
  (`app/lib/features/product/lookup/interfaces/lookup_provider.dart`;
  `app/lib/features/product/lookup/providers/product_lookup_provider.dart`)

## 8. Limits and Risks

- The cache primary key is `cacheKey` alone, while provider is a separate column. Reads verify the
  provider before returning a record, but identical identifiers across providers can overwrite
  each other's entries. [Implementation] (`app/lib/data/local/tables.dart`;
  `app/lib/features/product/lookup/repositories/cached_lookup_repository.dart`)
- A stale result is marked in `CachedLookupResult`, but the current `LookupResult?` provider
  contract does not propagate `isStale` or the structured failure to the UI. [Implementation]
- HTTP 429 is classified and stale data is attempted; no `Retry-After` delay or proactive request
  limiter is implemented. Provider quotas remain relevant. [Implementation] (`docs/api.md`, §2;
  `app/lib/features/product/lookup/clients/`)
- Expired records remain available for stale fallback. `deleteExpiredCaches()` exists, but automatic
  scheduled cleanup is not part of the lookup sequence. [Implementation]
- Tests use mocked HTTP responses and an in-memory Drift database; live provider behavior, airplane
  mode on a device, and Android database lifecycle wiring remain unverified. [Test]

## 9. Verification and Evidence

### Commands run

- `dart format` on the moved lookup source and `test/features/lookup/lookup_pipeline_test.dart`.
- `flutter analyze`.
- `flutter test test/features/lookup/lookup_pipeline_test.dart`.

### Results

- Formatting completed without changes. [Test]
- Flutter analysis reported no issues. [Test]
- All 12 lookup pipeline tests passed. [Test]
- Cache integration cases verify that a valid cache avoids the API call, a cache miss calls the
  API, a successful response updates the cache, and API failure returns stale data. [Test]

### Unverified

- Live API responses and real-device offline behavior were not tested.
- The screen-level presentation of `offline`, `rateLimited`, and other failure types remains
  unverified because the existing provider contract collapses missing data to `null`.
- Scheduled cache cleanup and device-specific database initialization remain unverified.

## 10. Interface and Doc Impact

| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| `LookupPipeline` constructor | yes | Accepts a cached repository for its default product and publication providers. |
| `LookupProvider` / `LookupResult` data contract | no wire change | Existing nullable `LookupResult` contract remains; structured repository failures are not yet forwarded through it. |
| I1–I7 | no | No capture/perception interface fields changed. |
| `docs/api.md`, `docs/design.md`, `docs/testing.md` | no | Existing API, persistence, and test guidance remains the source reference. |
| `docs/README.md` | yes | Added the T027 study note to the learning-document index. |
| `T027_Study_Note.md` | yes | Records design, implementation, limits, and test evidence. |

## 11. Sources

1. NexLens, `docs/task.md`, T013, T026, T027, T067, T075, and T082.
2. NexLens, `docs/api.md`, §2, Open Food Facts and Open Library integration rows.
3. NexLens, `docs/design.md`, §4 and §5.1, data flow and local persistence.
4. NexLens, `docs/decisions.md`, ADR-02 and ADR-10.
5. NexLens, `docs/testing.md`, unit, fixture, and degraded-service testing guidance.
6. NexLens, `docs/learning/T013_Study_Note.md`, `ApiCaches` schema; `T026_Study_Note.md`, lookup pipeline boundary.
7. Local implementation in `app/lib/features/product/lookup/` and test output from
   `app/test/features/lookup/lookup_pipeline_test.dart`. [Implementation]/[Test]

## 12. Open Questions

- Should `LookupProvider` and `LookupResult` carry structured lookup failures and stale-cache
  attribution so the UI can distinguish offline, rate-limited, and not-found states? Owner: Product
  and Mobile Leads.
- Should cache identity become provider-scoped if future providers can share the same identifier
  format? Owner: Mobile Lead.
- Should cache cleanup run on startup or be scheduled, rather than only being available as a
  database helper? Owner: Mobile Lead.