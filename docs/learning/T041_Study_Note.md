---
title: T041 Product Fixtures and Tests — Study Note
task_id: T041
sprint: SP03
branch: Task/T041-product-tests
owner: Pawani
status: draft
version: 0.1
last_updated: 2027-01-01
related_docs: [../task.md, ../product.md, ../testing.md, T026_Study_Note.md, T027_Study_Note.md]
requirements: [SRS FR-45–48, SRS FR-52/53, SRS IR-31/32, SRS NFR-60/61]
interfaces: [none]
---

# T041 Product Fixtures and Tests

## 1. Purpose

- T041 strengthens automated verification for the packaged-product and publication lookup lane
  without changing application behavior. [Doc] ([task.md](../task.md), T041)
- The lane runs from barcode validation and ISBN routing through a provider, its HTTP client and
  optional cached repository, returning product/publication data as a unified result. [Test]
  ([lookup_pipeline.dart](../../app/lib/features/product/lookup/services/lookup_pipeline.dart);
  [lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))
- This work supports packaged-product lookup and attribution requirements and the fixture-based
  integration test policy. [Doc] ([product.md](../product.md), §3; [testing.md](../testing.md), §§2–4)

## 2. Scope

### In scope

- Reusable response fixtures for successful, not-found, malformed, empty-object, and server-error
  cases. The existing valid product fixture is reused for network, cache-hit, and stale-cache tests.
  [Test] ([fixtures/](../../app/test/features/product/lookup/fixtures/))
- Mocked HTTP tests for Open Food Facts and Open Library success and failure handling, provider
  mappings, cache transitions, and pipeline result metadata. [Test]
  ([open_food_facts_client_test.dart](../../app/test/features/product/lookup/open_food_facts_client_test.dart);
  [open_library_client_test.dart](../../app/test/features/product/lookup/open_library_client_test.dart);
  [lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))
- Assertions for identifiers, parsed model fields, attribution, fetched time, and cache flags.
  [Test] ([lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))

### Explicitly out of scope

- Production-code changes, live HTTP requests in unit tests, UI behavior changes, and new cache
  behavior. [Test] (T041 changes are limited to tests and fixtures.)
- Unknown-barcode text fallback and offer enrichment are separate product-lane tasks. [Doc]
  ([task.md](../task.md), T053 and T040)

## 3. Concepts and How It Works

- **Recorded fixtures:** Tests read JSON response bodies from the test fixture directory, so
  response parsing and provider mapping are deterministic and do not depend on external services.
  [Test] ([fixtures/](../../app/test/features/product/lookup/fixtures/);
  [testing.md](../testing.md), §2)
- **Failure boundaries:** HTTP 404 and Open Food Facts not-found responses resolve to no record;
  timeouts and server errors are represented as lookup failures. The tests verify these outcomes
  at the client/provider boundary. [Test]
  ([open_food_facts_client_test.dart](../../app/test/features/product/lookup/open_food_facts_client_test.dart);
  [open_library_client_test.dart](../../app/test/features/product/lookup/open_library_client_test.dart))
- **Provider result metadata:** Product and publication providers attach their normalized
  identifier, model, source attribution, and fetch/cache metadata to the lookup outcome. [Test]
  ([product_lookup_provider.dart](../../app/lib/features/product/lookup/providers/product_lookup_provider.dart);
  [publication_lookup_provider.dart](../../app/lib/features/product/lookup/providers/publication_lookup_provider.dart))
- **Cache states:** A valid cache entry bypasses HTTP; a miss fetches and stores a response; a
  corrupt cache entry is discarded before a fresh lookup; an expired entry may supply a stale
  result when the API fails. [Test]
  ([cached_lookup_repository.dart](../../app/lib/features/product/lookup/repositories/cached_lookup_repository.dart);
  [lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))
- **Unified result:** Successful recognition includes product/publication fields, source data, and
  `fetched_at`, `is_cached`, and `is_stale`; stale fallback also carries a warning and failure
  reason. [Test]
  ([lookup_pipeline.dart](../../app/lib/features/product/lookup/services/lookup_pipeline.dart);
  [lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))

## 4. Inputs and Outputs

| Direction | Name | Format / type | Notes |
|---|---|---|---|
| In | Product identifier / ISBN | `String` | Test inputs use valid product barcodes and ISBNs; empty values are also covered. |
| In | HTTP response | Mocked status and fixture body | Covers success, not found, empty object, malformed JSON, timeout, 404, and 500. |
| In | Cache record | Fixture JSON and expiry time in in-memory Drift database | Exercises fresh hit, miss, corrupt entry, stale fallback, and cached publication. |
| Out | Provider result | `LookupOutcome` with `LookupResult` | Includes model data, normalized identifier, source, fetch time, and cache flags. |
| Out | Recognition result | `UnifiedResult` | Includes lookup payload, source attribution, stale warning, and failure reason where relevant. |

## 5. Options Considered

| Option | Pros | Cons | Verdict |
|---|---|---|---|
| Reuse existing product/book fixtures for provider and cache paths | Avoids duplicated response payloads and keeps parsing/cache tests aligned with the same records. [Test] | The product fixture’s identifier-bearing image path is illustrative and the cache tests use a separately checksum-valid key. [Test] | Selected. |
| Create a different JSON response for each test | Each test could have minimal bespoke data. [Inferred] | Duplicates response shapes and increases fixture drift risk. [Inferred] | Rejected where an existing fixture already covers the needed model. |
| Exercise external APIs from automated tests | Could observe live service behavior. [Inferred] | Makes tests network-dependent and nondeterministic; project testing rules reserve live-service checks separately. [Doc] ([testing.md](../testing.md), §2) | Rejected. |

## 6. Decision

- **Chosen approach:** ADD — expand fixture-backed unit/integration tests using mocked HTTP and the
  existing in-memory database test pattern.
- **Reason:** This covers the requested Product Lane branches while preserving existing production
  behavior and avoiding real network calls. [Test]
- **ADR:** None; this is a test-coverage task and does not change architecture or interfaces.

## 7. Implementation Notes

- **Test locations:** Client tests are in
  [open_food_facts_client_test.dart](../../app/test/features/product/lookup/open_food_facts_client_test.dart)
  and
  [open_library_client_test.dart](../../app/test/features/product/lookup/open_library_client_test.dart).
  Provider, pipeline, and cache integration cases are in
  [lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart).
- **Fixtures:** Existing product and book JSON fixtures were extended with nutrition, publisher,
  and cover fields. Shared fixtures were added for not-found, empty-object, malformed body,
  malformed product fields, and server-error responses.
- **Production impact:** No production files or runtime behavior were changed. [Test]
- **Dependencies:** No package or model changes.

## 8. Limits and Risks

- These tests verify behavior against recorded representative response bodies, not current live
  service schemas or service availability. [Test] ([testing.md](../testing.md), §2)
- Mocked timeouts and HTTP errors exercise failure handling but do not measure real network latency,
  retry behavior, or device performance. [Test]
- No new privacy or security behavior is introduced because the changes are limited to test data
  and test code. [Test]

## 9. Verification and Evidence

- Focused Product Lane tests passed: **50 tests**. [Test]
- Full `flutter test` passed: **311 tests**. Full `flutter test --coverage` also passed: **311
  tests**. [Test]
- `flutter test --coverage` reported **328/410 lines (80.0%)** across
  `lib/features/product/lookup/`; the client, provider, repository, lookup-service, and pipeline
  core subset measured **81.6%**. [Test] (`app/coverage/lcov.info`, generated by the coverage run)
- `git diff --check` passed. No live HTTP or device test was run. [Test]

## 10. Interface and Doc Impact

| Item | Changed? | What was updated |
|---|---|---|
| Interfaces I1–I7 | No | Tests assert existing behavior; no interface changed. |
| `design.md` / `api.md` / `ml.md` / `security.md` / `testing.md` | No | No production contract or test strategy change was needed. |
| `changelog.md` | Yes | Added an Unreleased SP03 entry for T041. |
| This study note | Yes | Records scope, decisions, test coverage, and limitations. |

## 11. Sources

1. NexLens, [Task Plan](../task.md), T041 Product fixtures and tests; accessed 2027-01-01.
2. NexLens, [Product Definition](../product.md), §3 Packaged Product; accessed 2027-01-01.
3. NexLens, [Test Strategy](../testing.md), §§2 and 4; accessed 2027-01-01.
4. NexLens, [Product and Publication Pipeline study note](T026_Study_Note.md) and
   [Product Cache study note](T027_Study_Note.md); accessed 2027-01-01.
5. Test evidence: Product Lane test files and generated `app/coverage/lcov.info`; run 2027-01-01.

## 12. Open Questions

- No T041-specific open question was identified. Live service contract verification remains outside
  these deterministic tests and should continue through the separately maintained smoke checks.