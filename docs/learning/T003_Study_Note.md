# Product API Smoke Checks

This note summarizes the Open Food Facts and Open Library reachability, rate-limit, and licensing
check for the product lookup lane [HLD §6.1; SRS IR-31/32; Brief §7].

## What a smoke check establishes

The script sends one small, read-only request to each provider and treats a 2xx response containing
a JSON object as reachable. It records latency and any rate-limit headers returned. This verifies
basic connectivity and response shape only; it does not measure a quota, validate product data, or
confirm license compliance. Missing rate-limit headers do not mean a service is unlimited.

The check is an opt-in Python developer utility, not part of the Flutter app. This fits the project
test strategy: live-service checks are separate from automated fixture tests, and CI does not call
real services [Test Strategy §2]. The utility's Python dependency is pinned in
[`backend/requirements.txt`](../../backend/requirements.txt).

## Provider findings

### Open Food Facts

- The API documentation recommends v3 for new integrations and marks v2 deprecated.
- Published read limits are 15 product requests per minute per IP and 10 search requests per minute
  per IP. These values come from provider documentation, not the smoke request.
- The database is under ODbL 1.0, individual database contents under DBCL 1.0, and product images
  under CC BY-SA 3.0. Image contents may have additional rights; retain required attribution and
  share-alike notices.

Sources: [API documentation and limits](https://openfoodfacts.github.io/openfoodfacts-server/api/),
[ODbL 1.0](https://opendatacommons.org/licenses/odbl/1.0/),
[DBCL 1.0](https://opendatacommons.org/licenses/dbcl/1.0/), and
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/deed.en).

### Open Library

- The API guidance publishes 1 request per second for unidentified clients and up to 3 requests per
  second for clients identified by a User-Agent and contact. It recommends caching and prohibits
  bulk use of the API.
- The licensing page could not be retrieved during this check. Do not assume one license applies to
  all catalog metadata and cover images; check the provider guidance and applicable record/source.
- License verification remains **TBD (owner: Backend Lead)**.

Sources: [API usage and rate limits](https://openlibrary.org/developers/api) and
[licensing](https://openlibrary.org/developers/licensing).

## Reachability evidence and region

On 2026-11-23, both endpoints returned HTTP 200 with JSON from the local developer workstation.
No rate-limit headers were returned. The recorded result is in
[`docs/operations/product-api-smoke-2026-11-23.json`](../operations/product-api-smoke-2026-11-23.json).

For this check, "development region" means the network egress of the machine or runner executing
the script. A `--region` or `NEXLENS_DEV_REGION` value only labels the report; it does not establish
the actual egress location. The local run does not confirm connectivity from a deployment region;
run the script on that region's configured development runner/network to verify it.

## Running the check

From the repository root:

```sh
python3 -m pip install -r backend/requirements.txt
NEXLENS_SMOKE_CONTACT="team-contact@example.org" \
  python3 backend/tests/smoke/smoke_test.py \
  --region "dev egress (operator label)" \
  --output docs/operations/product-api-smoke-latest.json
```

The contact is included in the request User-Agent. Run from the intended development network;
the region label is descriptive only.

## Lessons

- A reachability result, published quota, and license review are three different kinds of evidence;
  record each separately.
- Use a single request to check a service rather than intentionally probing its rate limit.
- Keep live checks out of CI and use recorded fixtures for repeatable automated tests.
- Treat record and image reuse rights as a separate review before integrating or displaying data.
