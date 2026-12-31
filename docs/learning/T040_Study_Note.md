---
title: T040 Offer Enrichment — Study Note
task_id: T040
sprint: SP03
branch: 53-t040-offer-enrichment
owner: Pawani
status: review
version: 1.0
last_updated: 2026-12-31
related_docs: [../task.md, ../design.md, ../ml.md, ../security.md, ../changelog.md]
requirements: [SRS FR-18, SRS FR-52, SRS FR-48]
interfaces: [none]
---

# T040 Offer Enrichment Integration — Study Note

## 1. Purpose

- T040 connects the existing T028 offer-enrichment prototype to successful packaged-product
  recognition so fixture-backed offers can accompany the recognized product. [Doc]
  ([task.md](../task.md), T028 and T040)
- The integration runs in `LookupPipeline` after a product lookup returns data and before the
  final `UnifiedResult` is returned; the product result card consumes the offers from its payload.
  [Test] ([lookup_pipeline.dart](../../app/lib/features/product/lookup/services/lookup_pipeline.dart);
  [product_result_card.dart](../../app/lib/features/result/presentation/widgets/product_result_card.dart))

## 2. Scope

### In scope

- Reuse `Offer`, `OfferResult`, `OfferProvider`, `OfferEnrichmentService`, and `MockOfferSource`.
  [Test] (T028 code paths listed in §7)
- Call enrichment once for a successful `LookupType.product` result, serialize offers into the
  result payload, and display them only when the list is non-empty. [Test]
  ([lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))
- Keep product recognition successful when enrichment returns an unavailable result. [Test]
  ([offer_enrichment_service.dart](../../app/lib/features/product/enrichment/services/offer_enrichment_service.dart))

### Explicitly out of scope

- Replacing the validated fixture source with a live commerce provider; the provider decision
  remains an open product question. [Doc] ([product.md](../product.md), Open Questions;
  [T028 study note](T028_Study_Note.md), §12)
- Shopping, checkout, scraping, affiliate links, payments, or price comparison. [Doc]
  ([product.md](../product.md), §4.3)
- Changing barcode resolution, product lookup/cache behavior, or enriching publication results.
  [Test] ([lookup_pipeline.dart](../../app/lib/features/product/lookup/services/lookup_pipeline.dart))

## 3. Concepts and How It Works

- **Provider boundary:** `OfferProvider.fetchOffers(productIdentifier)` supplies offers without
  coupling the pipeline to a particular source; the existing `OfferEnrichmentService` delegates to
  that provider. [Test]
  ([offer_provider.dart](../../app/lib/features/product/enrichment/providers/offer_provider.dart);
  [offer_enrichment_service.dart](../../app/lib/features/product/enrichment/services/offer_enrichment_service.dart))
- **Default source:** When no service is injected, `LookupPipeline` creates the existing service
  with `MockOfferSource`, which reads the registered JSON fixture and matches its
  `productIdentifier` to the recognized barcode. [Test]
  ([lookup_pipeline.dart](../../app/lib/features/product/lookup/services/lookup_pipeline.dart);
  [mock_offer_source.dart](../../app/lib/features/product/enrichment/sources/mock_offer_source.dart);
  [mock_offers.json](../../app/lib/features/product/enrichment/fixtures/mock_offers.json))
- **Recognition sequence:** (1) resolve and look up the barcode; (2) if lookup data exists and its
  type is `product`, call `fetchOffers` once with the lookup result's barcode; (3) add serialized
  offers to the payload, or an empty list when the offer result is unsuccessful; (4) return the
  normal resolved `UnifiedResult`. [Test]
  ([lookup_pipeline.dart](../../app/lib/features/product/lookup/services/lookup_pipeline.dart))
- **Payload/UI boundary:** `Offer` provides JSON conversion so the unified payload remains
  serializable. The result-card data adapter converts valid payload entries back to `Offer`; the
  card renders its Offers section only when that list is non-empty. [Test]
  ([offer.dart](../../app/lib/features/product/enrichment/models/offer.dart);
  [mock_result_data.dart](../../app/lib/features/result/domain/mock_result_data.dart);
  [product_result_card.dart](../../app/lib/features/result/presentation/widgets/product_result_card.dart))
- **Failure behavior:** `OfferEnrichmentService` maps provider `Exception`s to an unavailable
  `OfferResult`; unsuccessful results contribute no offers, so the recognized product is still
  returned without an Offers section. [Test]
  ([offer_enrichment_service.dart](../../app/lib/features/product/enrichment/services/offer_enrichment_service.dart);
  [lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))

```text
Successful product lookup
          |
          v
OfferEnrichmentService -> OfferProvider -> MockOfferSource / fixture
          |                                  |
          +-------- offers or empty ----------+
                           |
                           v
             UnifiedResult payload -> ProductResultCard
```

The fixture currently has one matching entry for barcode `5449000000996`; the pipeline integration
test verifies that the default source returns it. [Test]
([mock_offers.json](../../app/lib/features/product/enrichment/fixtures/mock_offers.json);
[lookup_pipeline_test.dart](../../app/test/features/lookup/lookup_pipeline_test.dart))

## 4. Inputs and Outputs

| Direction | Name | Format / type | Size / range | Notes (confidence values, errors) |
|---|---|---|---|---|
| In | Recognized product identifier | Barcode `String` | Existing lookup identifier | Uses the barcode returned in `LookupResult`; enrichment runs only for a successful product result. [Test] |
| In | Offer source | `OfferProvider` | One provider call per successful product recognition | Default is `MockOfferSource` behind `OfferEnrichmentService`; callers/tests may inject a service. [Test] |
| Out | Offers | `List<Offer>` serialized as JSON-compatible maps | Zero or more | Each entry includes store name, price, currency, product URL, and optional source identifier. [Test] |
| Out | Product UI | Offers section or no section | Visible only for a non-empty parsed list | Product details remain rendered if there are no offers or enrichment is unavailable. [Test] |

## 5. Options Considered

| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| Invoke the provider directly from the UI | Could keep the pipeline unchanged. [Inferred] | Moves enrichment responsibility into presentation and bypasses the existing service boundary. [Inferred] | Would add UI-side asynchronous handling; no measurement made. [Inferred] | Rejected; not aligned with the existing architecture. |
| Integrate the injected `OfferEnrichmentService` after successful product lookup | Reuses the provider boundary and result model; allows recognition to return without offers on provider failure. [Test] | Adds a sequential enrichment step to successful product recognition. [Inferred] | Uses the existing fixture by default; no new package or measured latency/cost. [Inferred] | Selected. |
| Enrich every lookup type or modify barcode lookup | Could apply enrichment more broadly. [Inferred] | Publications are not products, and changing lookup routing is unnecessary for T040. [Inferred] | No comparison measured. [Inferred] | Rejected; enrichment is restricted to product results. |

## 6. Decision

- **Chosen approach:** MODIFY — attach existing offer enrichment to successful product recognition and
  pass serialized offers through `UnifiedResult.payload`.
- **Reason:** This reuses the validated T028 provider/service/source and existing result models,
  keeps lookup and display boundaries intact, and degrades to an empty offer list without failing
  product recognition. [Test]
- **ADR:** No new ADR was needed; this is integration of the existing T028 prototype.

## 7. Implementation Notes

### Key code paths

- [Lookup pipeline](../../app/lib/features/product/lookup/services/lookup_pipeline.dart):
  optional `OfferEnrichmentService` injection; defaults to `MockOfferSource`; invokes enrichment
  after a successful product result.
- [Offer service](../../app/lib/features/product/enrichment/services/offer_enrichment_service.dart)
  and [provider interface](../../app/lib/features/product/enrichment/providers/offer_provider.dart):
  existing provider delegation and unavailable-result behavior.
- [Mock source](../../app/lib/features/product/enrichment/sources/mock_offer_source.dart) and
  [fixture](../../app/lib/features/product/enrichment/fixtures/mock_offers.json): existing
  barcode-matched offer data.
- [Offer model](../../app/lib/features/product/enrichment/models/offer.dart): JSON conversion for
  the unified result payload; no second offer model was added.
- [Product result adapter](../../app/lib/features/result/domain/mock_result_data.dart) and
  [card](../../app/lib/features/result/presentation/widgets/product_result_card.dart): typed offer
  conversion and conditional Offers section.
- [Lookup pipeline tests](../../app/test/features/lookup/lookup_pipeline_test.dart): integration,
  failure, empty-offer, exactly-once, fixture, and widget presentation checks.

No dependency or database changes were required. [Inferred]

## 8. Limits and Risks

- The default source is a local demonstration fixture, not a live or current price feed. Only
  identifiers represented in that fixture can return offers. [Test]
  ([mock_offers.json](../../app/lib/features/product/enrichment/fixtures/mock_offers.json))
- Provider failure is intentionally not surfaced as a recognition error; the UI receives no offers
  and hides the section. The user therefore does not see a separate offer-source warning. [Test]
- The UI displays store and price, but this task does not add link launching, purchasing, or price
  comparison. [Test]
- No new capture or personal data handling was introduced; the existing product barcode is passed
  as the offer lookup identifier. [Inferred]
- Real provider behavior, live price accuracy, latency, and real-device presentation were not
  measured. [Test]

## 9. Verification and Evidence

Commands run from `app/`:

- `flutter test test/features/lookup/lookup_pipeline_test.dart test/features/recognition/recognition_provider_test.dart`
  — both suites passed. [Test]
- `flutter analyze` on the changed implementation and related test files — no issues found. [Test]
- `git diff --check` — passed. [Test]

The added tests cover a matching fixture offer, custom-provider offers, no matching offers,
provider exception isolation, exactly one provider invocation, and showing/hiding the Offers
section while retaining product information. Existing lookup and recognition regression tests also
passed. [Test]

No device or live-source verification was run. [Test]

## 10. Interface and Doc Impact

| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| `LookupPipeline` constructor | Yes | Adds optional service injection; default recognition flow uses `MockOfferSource`. |
| `Offer`, `OfferResult`, `OfferProvider` contracts | No new contracts | Reuses the existing models/provider; `Offer` gains JSON conversion for the payload. |
| I1–I7 | No | The common pipeline interface and barcode input contract are unchanged. |
| Product result payload/UI | Yes | Adds a serializable `offers` list and conditionally renders the Offers section. |
| `design.md` / `api.md` / `ml.md` / `security.md` / `testing.md` | No | No shared API, recognition contract, or policy documentation was changed for this integration. |
| This study note | Yes | Records the T040 implementation and test evidence. |

## 11. Sources

1. NexLens, [task board](../task.md), T028 and T040.
2. NexLens, [product scope](../product.md), §4.3 and Open Questions.
3. NexLens, [design](../design.md), §4 End-to-end data flow.
4. NexLens, [T028 Offer Enrichment Prototype study note](T028_Study_Note.md).
5. Local implementation and regression evidence linked in §3, §7, and §9. Accessed 2026-12-31.

## 12. Open Questions

- Which future informational offer provider, if any, should replace the fixture source? Owner:
  Product Owner, as recorded in [product.md](../product.md), Open Questions.