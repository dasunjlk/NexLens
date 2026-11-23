# T004: Product API Study Note

**Task:** T004 — Product API smoke tests  
**Sprint:** SP00

## Summary

T004 verifies that NexLens can reach its two packaged-product and publication data providers:
Open Food Facts for EAN/UPC product records and Open Library for ISBN publication records.
The smoke checks record reachability, HTTP status, JSON validity, elapsed time, limit headers,
licence information and provider terms.

## Open Food Facts

- **Endpoint:** `https://world.openfoodfacts.org/api/v2/product/3017620422003.json`
- **Purpose:** Resolve one known EAN (`3017620422003`) and confirm that JSON responses are usable.
- **Required request header:** `User-Agent: NexLens/0.1 (SP00 API smoke check)`
- **Additional header:** `Accept: application/json`
- **Expected response:** HTTP 200 with a JSON object.
- **Relevant fields:** `product_name`, `brands`, `ingredients_text`, `nutriments`, `image_url`,
  `status`, and `status_verbose`.
- **Licence:** Open Food Facts data is available under ODbL 1.0; individual fields may have
  separate source licences.

## Open Library

- **Endpoint:** `https://openlibrary.org/isbn/9780140328721.json`
- **Purpose:** Resolve one known ISBN (`9780140328721`) and confirm that edition JSON is usable.
- **Required request header:** `User-Agent: NexLens/0.1 (SP00 API smoke check)`
- **Additional header:** `Accept: application/json`
- **Expected response:** HTTP 200 with a JSON object.
- **Relevant fields:** `title`, `authors`, `publishers`, `publish_date`, `covers`, `isbn_10`,
  `isbn_13`, `number_of_pages`, `works`, and `key`.
- **Licence and terms:** Provider data and source licences vary; the smoke report records the
  provider terms URL and does not assume one licence covers every returned field.

## Edge Cases

- HTTP 429 responses and `Retry-After` or rate-limit headers.
- Missing provider records or HTTP 404 responses.
- Malformed, invalid or unexpected JSON bodies.
- DNS, connection, TLS and network timeout failures.
- Providers that are reachable but temporarily fail or change response headers.

Limit values are reported rather than hard-coded, because provider quotas and headers may change.

## What I Learned

- Public API smoke checks should use identifiable User-Agent values rather than generic clients.
- JSON validity and HTTP success are separate checks: reachability alone is insufficient.
- Timeout, status, and elapsed-time data should be separate from provider licence metadata.
- Live-service checks are operators' diagnostic tools; CI should use fixtures or mocks for
  deterministic product-api behaviour [SRS §6.6; HLD §8.4].

## Official Documentation

- [Open Food Facts API documentation](https://openfoodfacts.github.io/openfoodfacts-server/api/)
- [Open Food Facts API v2 reference](https://openfoodfacts.github.io/openfoodfacts-server/api/ref-v2/)
- [Open Food Facts User-Agent guidance](https://openfoodfacts.github.io/openfoodfacts-server/api/tutorial-off-api/)
- [Open Food Facts terms of use](https://world.openfoodfacts.org/terms-of-use)
- [Open Food Facts data licence](https://world.openfoodfacts.org/data)
- [Open Library APIs](https://openlibrary.org/developers/api)
- [Open Library developer documentation](https://openlibrary.org/developers)

## Sources

- NexLens [API integration requirements](../api.md)
- NexLens [test strategy](../testing.md)
- NexLens [T004 task definition](../task.md)
- NexLens [Sprint SP00 plan](../project-management/NexLens_Sprint_Plan.md)