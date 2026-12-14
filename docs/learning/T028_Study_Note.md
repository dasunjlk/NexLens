# T028 Offer Enrichment Prototype — Study Note

## 1. Purpose

T028 prototypes a replaceable offer-enrichment step that can provide informational offer data
after a product has been recognized. The implementation is isolated from the product lookup
pipeline and uses a deterministic local fixture instead of a live commerce provider.
[Doc] ([task.md](../task.md), T028; [design.md](../design.md), §4)

## 2. Scope

### In scope

- An `Offer` model, an `OfferResult` wrapper, and the `OfferProvider` contract.
- `OfferEnrichmentService` as a provider-injected coordinator.
- A fixture-backed `MockOfferSource` for barcode `5449000000996`.
- Tests for offers found, no matching offer, fixture failure, and service/provider behavior.

### Explicitly out of scope

- Shopping, checkout, price comparison, scraping, affiliate links, payments, and live provider
  calls. Offers are informational; e-commerce scraping, affiliate links, and payments are out of
  scope. [Doc] ([product.md](../product.md), §4.3; task specification, T028)
- Lookup-pipeline redesign, database changes, and caching. The existing lookup/cache behavior is
  unchanged. [Test] ([offer_enrichment_test.dart](../../app/test/features/product/enrichment/offer_enrichment_test.dart))

## 3. Concepts and How It Works

- **Provider boundary:** `OfferProvider.fetchOffers(productIdentifier)` lets the service depend on
  a contract rather than a specific offer source. This keeps a future provider replaceable.
  [Doc] (task specification, T028)
- **Result states:** A successful result with an empty list means no fixture offer matched;
  `success: false` with a message reports an unavailable provider or fixture failure. [Test]
  ([offer_result.dart](../../app/lib/features/product/enrichment/models/offer_result.dart);
  [offer_enrichment_test.dart](../../app/test/features/product/enrichment/offer_enrichment_test.dart))
- **Fixture flow:** `MockOfferSource` loads the registered JSON asset, selects rows matching the
  requested product identifier, maps their store, price, currency, URL, and optional source ID
  into `Offer` objects, and returns them in `OfferResult`. [Test]
  ([mock_offers.json](../../app/lib/features/product/enrichment/fixtures/mock_offers.json);
  [mock_offer_source.dart](../../app/lib/features/product/enrichment/sources/mock_offer_source.dart))
- **Failure handling:** Fixture loading or parsing errors produce an unsuccessful result with a
  message rather than being reported as an empty successful result. [Test]
  ([offer_enrichment_test.dart](../../app/test/features/product/enrichment/offer_enrichment_test.dart))

```text
Recognized product identifier
            |
            v
OfferEnrichmentService
            |
            v
OfferProvider
            |
            v
MockOfferSource -> JSON fixture -> matching Offers / empty result
                       |
                       +----------> unsuccessful result on load/parse failure
```

The diagram reflects the mock source and service behavior exercised by the enrichment tests.
[Test] ([offer_enrichment_test.dart](../../app/test/features/product/enrichment/offer_enrichment_test.dart))

## 4. Inputs and Outputs

| Direction | Name | Format / type | Notes |
|---|---|---|---|
| In | Product identifier | `String` | Used to select matching fixture rows. [Test] |
| In | Fixture | JSON array asset | Each row contains `productIdentifier`, `store`, `price`, `currency`, `url`, and optional `sourceId`. [Test] |
| Out | Offer | `Offer` | Store name, numeric price, currency, product URL, optional source identifier. [Doc] (task specification, T028) |
| Out | Result | `OfferResult` | Offers plus success state and optional message; empty offers can be successful. [Test] |

The fixture currently contains one deterministic offer for `5449000000996`; an unknown identifier
returns a successful empty offer list. [Test]
([mock_offers.json](../../app/lib/features/product/enrichment/fixtures/mock_offers.json);
[offer_enrichment_test.dart](../../app/test/features/product/enrichment/offer_enrichment_test.dart))

## 5. Options Considered

| Option | Pros | Cons | Verdict |
|---|---|---|---|
| Keep mock data as Dart constants | Minimal setup. [Inferred] | Couples mock content to implementation and makes fixture replacement less direct. [Inferred] | Replaced by the fixture for this follow-up. |
| Load a bundled JSON fixture behind `OfferProvider` | Deterministic, testable, and leaves the provider boundary replaceable. [Test] | Requires the asset to be declared and loaded; it is not live offer data. [Test] | Selected for the prototype. |
| Call a real offer service | Could provide live data. [Inferred] | Requires a provider decision and is explicitly outside this prototype. [Doc] ([product.md](../product.md), §4.3; task specification, T028) | Deferred. |

## 6. Decision

- **Chosen approach:** ADD a fixture-backed mock implementation of `OfferProvider`.
- **Reason:** The fixture gives deterministic offer data for tests while keeping the provider
  contract available for a future implementation. No new ADR is required for this prototype.

## 7. Implementation Notes

- [Offer model](../../app/lib/features/product/enrichment/models/offer.dart),
  [result model](../../app/lib/features/product/enrichment/models/offer_result.dart), and
  [provider interface](../../app/lib/features/product/enrichment/providers/offer_provider.dart)
  separate offer data, outcomes, and source responsibilities.
- [Offer enrichment service](../../app/lib/features/product/enrichment/services/offer_enrichment_service.dart)
  receives the provider through dependency injection and coordinates the request.
- [Mock offer source](../../app/lib/features/product/enrichment/sources/mock_offer_source.dart)
  reads the fixture through Flutter's asset bundle; the fixture is registered in
  [pubspec.yaml](../../app/pubspec.yaml). Its asset bundle can be injected by tests.
- No new package, database table, cache, or lookup-pipeline integration was added.
- T028 follows the product lookup/cache implementation without modifying it; enrichment remains
  an optional separate step.

## 8. Limits and Risks

- The fixture is demonstration data, not a current price or a claim that the listed offer exists.
- Only the configured fixture identifiers can return offers. A future source must implement
  `OfferProvider` and define its own data and failure policy.
- Missing, unreadable, or malformed fixture data is returned as an unsuccessful result. The
  caller must handle that state.
- The prototype has no UI integration or real-device offer presentation verification.
- Provider choice remains open; the product documentation records offer-provider choice as an open
  question. [Doc] ([product.md](../product.md), Open Questions)

## 9. Verification and Evidence

Commands run from `app/`:

- `flutter analyze` — no issues reported. [Test]
- `flutter test` — all 160 tests passed. [Test]

The enrichment tests cover fixture parsing for the configured barcode, empty results for unknown
identifiers, fixture-load failure, service delegation, provider failure, and successful empty
results. [Test]
([offer_enrichment_test.dart](../../app/test/features/product/enrichment/offer_enrichment_test.dart))

Live provider behavior, UI presentation, and real-device behavior were not tested.

## 10. Interface and Doc Impact

| Item | Changed? | Impact |
|---|---|---|
| Product lookup / T027 cache | No | Existing lookup result and cache behavior are unchanged. |
| I1–I7 | No | No pipeline interface contract changed. |
| Offer provider contract | Yes | Added the replaceable `OfferProvider` boundary for offer retrieval. |
| `docs/changelog.md` | Yes | Records the T028 prototype and fixture-backed mock source. |
| `docs/README.md` | Yes | Links this study note in the learning index. |

## 11. Sources

1. NexLens, [task.md](../task.md), T028 Offer Enrichment Prototype.
2. NexLens, [product.md](../product.md), §4.2–4.3 and Open Questions.
3. NexLens, [design.md](../design.md), §4 End-to-end data flow.
4. NexLens, [learning-folder conventions](README.md).
5. Local implementation and test evidence linked in sections 3, 7, and 9.

## 12. Open Questions

- Which future informational offer provider, if any, should implement `OfferProvider`? Owner:
  Product Owner (product.md, Open Questions).
- Where and how should optional offers be presented after a successful product lookup? Owner:
  Product and Mobile Leads; downstream integration is not part of this prototype.