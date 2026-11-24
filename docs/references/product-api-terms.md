# Product API limits and licence record

Checked: 2026-11-23. Provider terms can change; re-check the linked official pages before
deployment and at each feasibility review [SRS C-21, NFR-96].

## Open Food Facts

- **Published read limits:** 15 product-read requests per minute per IP address; 10 search
  requests per minute per IP address. Limits may also apply per end user when requests originate
  directly from a client. Exceeding limits can result in blocking; global limits may return HTTP
  503. These are provider-published limits, not values inferred from a single smoke-test request.
- **Data terms:** The database is under ODbL 1.0; individual database contents are under DBCL 1.0.
  Product images are under CC BY-SA 3.0 and may contain elements with separate rights. Preserve
  required attribution and share-alike notices; do not assume every image is cleared for reuse.
- **API guidance:** The current API is v3; v2 is deprecated. Read the API terms and usage guidance,
  identify the application with a custom User-Agent, and cache responses where practical.
- **Official sources:** [API documentation and limits](https://openfoodfacts.github.io/openfoodfacts-server/api/),
  [terms of use](https://world.openfoodfacts.org/terms-of-use),
  [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1.0/),
  [DBCL 1.0](https://opendatacommons.org/licenses/dbcl/1.0/),
  [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/deed.en).

## Open Library

- **Published API limits:** 1 request per second for unidentified requests; up to 3 requests per
  second for identified requests with an application `User-Agent` and contact email or phone.
  Open Library asks clients to cache responses and not use the API for bulk data access. These are
  published request-rate guidelines, not a result measured by the smoke check.
- **Metadata and cover rights:** Open Library directs API users to its licensing page. Do not assume
  the same rights apply to catalog metadata and cover images; check the official licensing guidance
  and applicable record/source before reuse. The licensing page was not retrievable during this
  check, so no single blanket license for returned records or covers is asserted here.
- **Official sources:** [API usage and rate limits](https://openlibrary.org/developers/api),
  [licensing](https://openlibrary.org/developers/licensing),
  [bulk data](https://openlibrary.org/developers/dumps).
## Open Questions

- Open Library metadata and cover license verification — **TBD (owner: Backend Lead)**. Confirm the
  applicable attribution and reuse rules from the linked licensing guidance before displaying or
  redistributing those materials.

## Smoke-check interpretation

Run the opt-in check from the development egress network; it makes one small, read-only JSON request
to each API. Here, "development region" means the network egress of the machine or runner executing
the script, not a Flutter flavor, user location, or label by itself. `--region` and
`NEXLENS_DEV_REGION` only add an operator-supplied report label; they do not detect or verify
egress. To confirm a deployment region, run the script on that region's configured development
runner/network.

Install the pinned HTTP dependency with `python3 -m pip install -r backend/requirements.txt`.
Set `NEXLENS_SMOKE_CONTACT` to include a contact in the request User-Agent. The JSON report records
the HTTP result, latency, content type, and any returned rate-limit headers. Missing rate-limit
headers do not establish an unlimited quota. The published limits and terms above come from the
linked provider documentation, not the live probe.
