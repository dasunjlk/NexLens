---
title: T026 Product and Publication Pipeline — Study Note
task_id: T026
sprint: SP02
branch: Task/T026-product-pipeline
owner: Pawani
status: review
version: 1.0
last_updated: 2026-12-11
related_docs: [../task.md, ../product.md, ../api.md, ../design.md, ../decisions.md, ../testing.md]
requirements: [SRS FR-45–49, SRS IR-31, SRS IR-32, HLD §6.1]
interfaces: [I7]
---

# T026 Product and Publication Pipeline

## 1. Purpose

- T026 adds the application-level lookup pipeline that receives a decoded barcode and resolves
  it to product or publication data. [Doc] (`docs/task.md`, T026)
- ISBN values are routed to Open Library; all other values are routed to Open Food Facts.
  [Doc] (`docs/product.md`, Packaged Product; `docs/decisions.md`, ADR-10)
- The returned result includes the detected lookup type and source attribution, allowing later
  UI and cache layers to consume the same normalized shape. [Implementation]
- This task builds on barcode validation (T011), API clients (T012), and the project pipeline
  direction (T014). [Doc] (`docs/task.md`, T026 dependencies)

## 2. Scope

### In scope

- ISBN-10 and ISBN-13 checksum-aware detection.
- Routing publication lookups to `PublicationLookupProvider`.
- Routing product lookups to `ProductLookupProvider`.
- Reusing the existing `OpenFoodFactsClient`, `OpenLibraryClient`, `FoodProduct`, and
  `BookInfo` classes. [Implementation]
- Returning `LookupResult` values with source name and source URL.
- Dependency injection for testability and replacement providers.
- Unit tests for ISBN detection and provider routing.

### Explicitly out of scope

- Barcode capture and decoding, which remain handled by T011. [Doc] (T011)
- API client implementation or duplicate external-service clients, which remain handled by
  T012. [Implementation]
- UI result presentation and changes to existing result widgets. [Doc] (`docs/task.md`)
- Local caching, offline serving, and rate-limit handling, which belong to T027. [Doc]
  (`docs/task.md`, T027)
- Offer lookup or price comparison, which belongs to later product tasks. [Doc]
  (`docs/task.md`, T028/T040)
- Unknown-barcode label OCR fallback. [Doc] (`docs/decisions.md`, ADR-10)

## 3. Concepts and How It Works

### Lookup type

- `LookupType.product` represents a packaged-product lookup.
- `LookupType.publication` represents an ISBN publication lookup.
- `LookupResult` carries the normalized barcode, lookup type, provider data, and source metadata.
  [Implementation]

### ISBN detection

- Hyphens and whitespace are removed before validation. [Implementation]
- An ISBN-10 must contain nine digits, an optional final `X`, and pass modulo-11 validation.
- An ISBN-13 must start with `978` or `979` and pass EAN-13 checksum validation.
- Detection reuses `ChecksumValidator` from T011 instead of introducing duplicate checksum logic.
  [Implementation]

### Provider separation

- `LookupProvider` defines the common async `lookup(String barcode)` operation.
- `ProductLookupProvider` calls `OpenFoodFactsClient.getProductByBarcode()` and wraps a
  `FoodProduct` with Open Food Facts attribution. [Implementation]
- `PublicationLookupProvider` normalizes the ISBN and calls
  `OpenLibraryClient.getBookByIsbn()`, wrapping a `BookInfo` with Open Library attribution.
  [Implementation]
- `LookupPipeline` owns routing only. It does not parse API responses or implement HTTP.
  [Implementation]

### Lookup flow

```text
Decoded barcode
      |
      v
LookupPipeline
      |
      +-- valid ISBN-10 or ISBN-13 --> PublicationLookupProvider
      |                                      |
      |                                      v
      |                              OpenLibraryClient
      |                                      |
      |                                      v
      |                                  LookupResult
      |
      +-- otherwise -----------------> ProductLookupProvider
                                             |
                                             v
                                     OpenFoodFactsClient
                                             |
                                             v
                                         LookupResult
```

## 4. Inputs and Outputs

| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Barcode | `String` | 10–13 supported characters after trimming | Hyphens and whitespace are removed for ISBN detection |
| Out | Lookup type | `LookupType` | `product` or `publication` | Selected by checksum-aware ISBN detection |
| Out | Lookup data | `Object?` containing `FoodProduct` or `BookInfo` | One provider model or `null` | `null` means lookup data was not resolved |
| Out | Source name | `String?` | Open Food Facts or Open Library | Included for resolved provider results |
| Out | Source URL | `String?` | Public source record URL | Uses the normalized barcode or ISBN |
| Out | Source type | `String?` | Database provider type | Describes the external data source category |

## 5. Options Considered

| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| ISBN checksum detection plus existing validators | Reuses T011, distinguishes publications reliably, no extra dependency | Requires a valid ISBN checksum; malformed ISBNs become product lookups | Local CPU only; no API cost | **KEEP** |
| Detect ISBN by length/prefix only | Simple and fast | Does not validate ISBN-10/ISBN-13 checksum; routes invalid values incorrectly | Local CPU only | **REJECT** |
| Provider routing inside UI or widgets | Fastest initial implementation | Violates separation of concerns and makes testing difficult | No package cost; high maintenance cost | **REJECT** |
| Separate product and publication providers behind a shared interface | Reuses API clients, testable through dependency injection, clear responsibilities | Adds small lookup model/provider layer | Existing `http` dependency; external API latency remains | **KEEP** |

## 6. Decision

- **Chosen approach:** Add a small lookup interface and two provider implementations, with
  `LookupPipeline` responsible only for ISBN detection and provider routing.
- **Reason:** This preserves separation among decoding, HTTP clients, provider adaptation, and
  routing. It also makes the pipeline testable without live network access and avoids duplicate
  API clients or models. [Inferred]
- **Reused components:** T011's `ChecksumValidator`, T012's existing clients, and T012's existing
  `FoodProduct` and `BookInfo` models. [Implementation]
- **ADR impact:** This implements the barcode-first routing direction in ADR-10 and does not
  introduce visual product matching or an offline cache. [Doc] (`docs/decisions.md`, ADR-10)

## 7. Implementation Notes

### Key code paths

- [Lookup type](../../app/lib/features/lookup/models/lookup_type.dart): product/publication enum.
- [Lookup result](../../app/lib/features/lookup/models/lookup_result.dart): normalized pipeline result
  and source fields.
- [Lookup provider interface](../../app/lib/features/lookup/interfaces/lookup_provider.dart):
  shared provider contract.
- [Product provider](../../app/lib/features/lookup/providers/product_lookup_provider.dart):
  Open Food Facts adapter.
- [Publication provider](../../app/lib/features/lookup/providers/publication_lookup_provider.dart):
  Open Library adapter.
- [Lookup pipeline](../../app/lib/features/lookup/services/lookup_pipeline.dart): ISBN detection
  and routing.
- [Barcode checksum validator](../../app/lib/features/product/barcode/validators/checksum_validator.dart):
  ISBN/EAN/UPC validation reused by the pipeline.
- [Open Food Facts client](../../app/lib/features/product/lookup/clients/open_food_facts.dart):
  existing external product client.
- [Open Library client](../../app/lib/features/product/lookup/clients/open_library.dart):
  existing external publication client.

### Dependency injection

- `LookupPipeline` accepts optional product and publication provider instances.
- Both concrete providers accept optional existing API clients.
- Default construction creates `OpenFoodFactsClient` and `OpenLibraryClient`, while tests can
  supply recording or fake providers. [Implementation]

### Existing model reuse

- `FoodProduct` now optionally retains Open Food Facts nutriment data as an immutable map.
- `BookInfo` remains the existing publication model and is not duplicated. [Implementation]
- Provider attribution is attached outside those existing API models, keeping the external DTO
  classes reusable. [Inferred]

## 8. Limits and Risks

- A syntactically valid ISBN does not guarantee that Open Library has a record. The provider
  returns `null` if the API misses or fails. [Implementation]
- Invalid ISBN checksums are treated as products rather than publication lookups. [Implementation]
- ISBN-10 and ISBN-13 use hyphen/space normalization, but unsupported punctuation remains rejected
  or routed according to the checksum result. [Inferred]
- External availability, malformed responses, and HTTP failures are handled by the existing
  clients, which return `null` for empty input and unsuccessful lookups. [Implementation]
- The pipeline does not cache responses or implement retries; T027 owns that behavior. [Doc]
  (`docs/task.md`, T027)
- Source attribution currently identifies the provider; cover-image licence and detailed provider
  licence terms require separate presentation policy. [Doc] (`docs/api.md`; `docs/security.md`)
- `LookupResult.data` is `Object?` rather than a sealed product/publication union. Callers should
  check `lookupType` before consuming the model; a future contract can replace this with a
  typed union if the architecture requires it. [Inferred]

## 9. Verification and Evidence

### Commands run

- `dart format lib/features/lookup lib/features/product/lookup/models/food_product.dart`
- `flutter test test/features/lookup/lookup_pipeline_test.dart test/features/product/lookup/open_food_facts_client_test.dart test/features/product/lookup/open_library_client_test.dart`
- `flutter analyze lib/features/lookup lib/features/product/lookup test/features/lookup/lookup_pipeline_test.dart`

### Results

- All targeted lookup and API-client tests passed. [Test]
- Flutter analysis reported no issues. [Test]
- Tests cover valid ISBN-13 routing, ISBN-10 detection, and non-ISBN product routing. [Test]
- Existing Open Food Facts fixture parsing and Open Library fixture parsing remain passing.
  [Test]

### Unverified

- Live API responses were not required for the automated verification.
- Real-device barcode-to-result integration remains for T032/T033.
- Offline caching and failure-policy behavior remain for T027.
- UI presentation remains outside this task.

## 10. Interface and Doc Impact

| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Lookup interface | yes | Added `LookupProvider.lookup()` and the normalized `LookupResult` model |
| I7 capture/perception interface | no direct wire change | Future capture flow can pass decoded barcode strings into the pipeline |
| Product/publication data contracts | implementation only | Reuses T012 `FoodProduct` and `BookInfo`; source fields are pipeline metadata |
| `docs/api.md` | no | Provider endpoints and attribution limits were already documented |
| `docs/decisions.md` | no | Implementation follows existing ADR-10 barcode-first behavior |
| UI widgets | no | No result presentation changes |
| Cache/offline behavior | no | Deferred to T027 |
| This study note | yes | Documents T026 design, implementation, and verification |

## 11. Sources

1. NexLens, `docs/task.md`, T011, T012, T014, T026 and T027.
2. NexLens, `docs/product.md`, Packaged Product domain.
3. NexLens, `docs/api.md`, Open Food Facts and Open Library service table.
4. NexLens, `docs/decisions.md`, ADR-10: Products resolved barcode-first.
5. NexLens, `docs/design.md`, capture/perception and interface sections.
6. NexLens, `docs/testing.md`, unit-test and fixture strategy.
7. Local implementation and test output for T026. [Implementation]/[Test]

## 12. Open Questions

- Should `LookupResult.data` become a typed sealed union or use a generic payload in later tasks?
  Owner: Mobile Lead.
- Should the pipeline expose the source as a shared `SourceAttribution` model from the common
  pipeline contracts? Owner: System Architect.
- Should lookup failures distinguish "provider unavailable", "not found", and "invalid barcode"
  in T027/T053? Owner: Product and Mobile Leads.
