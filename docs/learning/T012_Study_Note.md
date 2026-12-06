---
title: Open Food Facts and Open Library API Clients — Study Note
task_id: T012
sprint: SP01
branch: Task/T012-api-clients
owner: Pawani
status: review
version: 1.0
last_updated: 2026-11-30
related_docs: [../task.md, ../design.md, ../testing.md, ../product.md]
requirements: [SRS IR-31, IR-32]
interfaces: [I7]
---

# Open Food Facts and Open Library API Clients

## 1. Purpose

- T012 implements external lookup clients required for the Packaged Product domain.
- The task provides API communication between verified barcode/ISBN values and external information sources.
- Open Food Facts provides packaged food product information, while Open Library provides publication information using ISBN lookup.

- The component sits after barcode decoding and validation in the product pipeline:



- Linked requirements include packaged product recognition and lookup support for product/publication information. [Doc]

---

## 2. Scope

### In scope for this task:

- Open Food Facts API client implementation. [Implementation]
- Open Library API client implementation. [Implementation]
- HTTP communication using the Dart `http` package. [Implementation]
- JSON response parsing into application models. [Implementation]
- Recorded API response fixtures for offline testing. [Test]
- Offline unit tests using fake HTTP responses. [Test]

### Explicitly out of scope:

- Barcode scanning and decoding. [Doc] (handled by T011)
- Camera capture and image processing. [Doc]
- Food image recognition from captured images. [Doc]
- UI screens and user interaction flows. [Doc]
- Live API dependency during automated tests. [Test]
- Product recommendation, price comparison, or commerce features. [Doc]

---

## 3. Concepts and How It Works

### API Client

- An API client is a software component responsible for communicating with an external service and converting responses into application data models. [Inferred]
- It separates external data sources from the rest of the application pipeline. [Inferred]

### Open Food Facts API

- Open Food Facts is a public database providing information about packaged food products. [Doc]
- The client uses barcode values to request product information. [Implementation]

Flow:
Barcode
|
v
OpenFoodFactsClient
|
v
HTTP GET request
|
v
JSON response
|
v
FoodProduct model


API behaviour:

- Request format:
GET https://world.openfoodfacts.org/api/v2/product/{barcode}.json


- Successful responses contain:
  - status value
  - product object
  - product metadata fields

[Implementation]

---

### Open Library API

- Open Library provides book information through ISBN-based lookup. [Doc]
- The client retrieves publication metadata and converts JSON responses into `BookInfo`. [Implementation]

Flow:
ISBN
|
v
OpenLibraryClient
|
v
HTTP GET request
|
v
JSON response
|
v
BookInfo model


API behaviour:

- Request format:
GET https://openlibrary.org/isbn/{isbn}.json


[Implementation]

---

### Error Handling

- Empty barcode or ISBN values return `null`. [Implementation]
- Non-success HTTP responses return `null`. [Implementation]
- Invalid JSON responses return `null`. [Implementation]

---

## 4. Inputs and Outputs

| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Barcode | String | Product barcode value | Used for Open Food Facts lookup |
| In | ISBN | String | Book identifier | Used for Open Library lookup |
| Out | FoodProduct | Dart model | Product metadata | Contains product name, brand, image URL, ingredients |
| Out | BookInfo | Dart model | Book metadata | Contains title, authors, publication information |
| Out | API errors | null | Failed request cases | Returned when lookup cannot complete |

---

## 5. Options Considered

| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| HTTP client using Dart `http` package | Simple, lightweight, testable, already supported by Flutter ecosystem | Requires manual request/error handling | No additional service cost | KEEP |
| Dio package | More features such as interceptors and advanced configuration | Adds another dependency for a simple API client | Additional package dependency | REJECT |
| Direct API calls inside UI | Quick implementation | Poor separation, difficult testing and maintenance | Higher maintenance cost | REJECT |

---

## 6. Decision

- **Chosen approach:** KEEP — Separate API client classes using Dart `http`.

- **Reason:**
  - Keeps external API communication separated from UI and business logic.
  - Supports dependency injection through `http.Client`.
  - Allows offline fixture-based testing without network dependency.

- **ADR:** No ADR created because this follows the existing feature architecture and is not a major system-wide decision.

---

## 7. Implementation Notes

### Dependencies

- Added dependency:
http: 1.2.2


[Implementation]

### Key code paths
lib/features/product/lookup/

clients/
├── open_food_facts.dart
└── open_library.dart

models/
├── food_product.dart
└── book_info.dart


Tests:
test/features/product/lookup/

fixtures/
├── open_food_facts_product.json
└── open_library_book.json

open_food_facts_client_test.dart
open_library_client_test.dart


### Implementation details

- Clients accept optional `http.Client` instances.
- Production code uses the default HTTP client.
- Tests inject fake clients returning recorded fixture responses.

[Implementation]

### Gotchas

- API tests should not depend on live internet access.
- Fixture responses must match the external API JSON format.
- Only required fields are stored in models.

---

## 8. Limits and Risks

- External API availability may affect live lookup features. [Inferred]
- API response formats may change in future versions. [Inferred]
- Missing products or books return `null` and require future fallback handling. [Implementation]
- Network latency is not measured because automated tests use offline fixtures. [Test]
- API authentication keys are not required for current public endpoints. [Implementation]

---

## 9. Verification and Evidence

Tests performed:

- `flutter analyze`
  - Completed successfully.
  - Existing Flutter deprecation info messages were unrelated to T012 changes. [Test]

- Offline client tests:
  - Open Food Facts fixture parsing verified. [Test]
  - Open Library fixture parsing verified. [Test]
  - Error handling cases verified using fake HTTP responses. [Test]

Testing approach:
Fixture JSON
|
v
Fake HTTP Client
|
v
API Client
|
v
Model Object


Remaining unverified:

- Real-device product lookup flow.
- Integration with future UI and capture pipeline.

---

## 10. Interface and Doc Impact

| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | No | I7 data flow extended through lookup support, but interface contract unchanged |
| design.md | No | No architecture changes |
| api.md | No | API clients implemented locally |
| ml.md | No | No ML changes |
| security.md | No | No security model changes |
| testing.md | No | Fixture testing added for T012 |

---

## 11. Sources

1. Open Food Facts API documentation. [Doc]
   https://world.openfoodfacts.org/data

2. Open Library API documentation. [Doc]
   https://openlibrary.org/developers/api

3. Team Cyclops project documentation:
   - docs/product.md
   - docs/design.md
   - docs/testing.md

4. Local implementation and test results. [Test]

---

## 12. Open Questions

- Should additional product data fields be added to `FoodProduct` in future tasks? [TBD]
- Should lookup failures have user-facing fallback messages? [TBD]
- Should API responses be cached locally for repeated lookups? [TBD]
