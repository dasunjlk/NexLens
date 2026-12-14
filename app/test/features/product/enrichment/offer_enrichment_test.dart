import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/product/enrichment/models/offer.dart';
import 'package:nexlens/features/product/enrichment/models/offer_result.dart';
import 'package:nexlens/features/product/enrichment/providers/offer_provider.dart';
import 'package:nexlens/features/product/enrichment/services/offer_enrichment_service.dart';
import 'package:nexlens/features/product/enrichment/sources/mock_offer_source.dart';

class _FailingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw Exception('fixture unavailable');
  }
}

class _FakeOfferProvider implements OfferProvider {
  _FakeOfferProvider(this.result);

  final Future<OfferResult> Function(String productIdentifier) result;

  @override
  Future<OfferResult> fetchOffers(String productIdentifier) =>
      result(productIdentifier);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MockOfferSource', () {
    test('returns the deterministic offer for the supported barcode', () async {
      final result = await MockOfferSource().fetchOffers('5449000000996');

      expect(result.success, isTrue, reason: result.message);
      expect(result.offers, hasLength(1));
      expect(result.offers.single.storeName, 'Demo Store');
      expect(result.offers.single.price, 3.50);
      expect(result.offers.single.currency, 'USD');
      expect(result.offers.single.productUrl, 'https://example.com/product');
      expect(result.offers.single.sourceIdentifier, 'mock');
    });

    test('returns a successful empty result when no offer exists', () async {
      final result = await MockOfferSource().fetchOffers('unknown-product');

      expect(result.success, isTrue, reason: result.message);
      expect(result.offers, isEmpty);
      expect(result.message, isNull);
    });

    test(
      'returns an unsuccessful result when the fixture cannot be loaded',
      () async {
        final result = await MockOfferSource(assetBundle: _FailingAssetBundle())
            .fetchOffers('5449000000996');

        expect(result.success, isFalse);
        expect(result.offers, isEmpty);
        expect(result.message, contains('fixture unavailable'));
      },
    );
  });

  group('OfferEnrichmentService', () {
    test('returns offers from its provider', () async {
      const offer = Offer(
        storeName: 'Injected Store',
        price: 2.25,
        currency: 'USD',
        productUrl: 'https://example.com/injected-product',
      );
      final service = OfferEnrichmentService(
        provider: _FakeOfferProvider(
          (_) async => OfferResult.successful(offers: const [offer]),
        ),
      );

      final result = await service.fetchOffers('product-123');

      expect(result.success, isTrue);
      expect(result.offers, [offer]);
    });

    test('returns an unsuccessful result when the provider throws', () async {
      final service = OfferEnrichmentService(
        provider: _FakeOfferProvider((_) async {
          throw Exception('provider unavailable');
        }),
      );

      final result = await service.fetchOffers('product-123');

      expect(result.success, isFalse);
      expect(result.offers, isEmpty);
      expect(result.message, contains('provider unavailable'));
    });

    test('preserves an empty successful result from the provider', () async {
      final service = OfferEnrichmentService(
        provider: _FakeOfferProvider(
          (_) async => OfferResult.successful(offers: const []),
        ),
      );

      final result = await service.fetchOffers('product-with-no-offers');

      expect(result.success, isTrue);
      expect(result.offers, isEmpty);
    });
  });
}
