import '../clients/open_food_facts.dart';
import '../interfaces/lookup_provider.dart';
import '../models/food_product.dart';
import '../models/lookup_failure.dart';
import '../models/lookup_outcome.dart';
import '../models/lookup_result.dart';
import '../models/lookup_type.dart';
import '../repositories/cached_lookup_repository.dart';

/// Resolves product barcodes through Open Food Facts.
class ProductLookupProvider implements LookupProvider {
  ProductLookupProvider({
    OpenFoodFactsClient? client,
    OpenFoodFactsClient? openFoodFactsClient,
    this.cachedLookupRepository,
  }) : _client = client ?? openFoodFactsClient ?? OpenFoodFactsClient();

  final OpenFoodFactsClient _client;
  final CachedLookupRepository? cachedLookupRepository;

  @override
  Future<LookupOutcome> lookup(String barcode) async {
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) {
      return const LookupOutcome(
        failure: LookupFailure(
          LookupFailureType.cacheMiss,
          message: 'Lookup barcode is empty.',
        ),
      );
    }

    final repository = cachedLookupRepository;
    final FoodProduct? product;
    final LookupFailure? failure;
    final bool isCached;
    final bool isStale;
    final DateTime? fetchedAt;
    if (repository != null) {
      final outcome = await repository.lookup(
        normalizedBarcode,
        CachedLookupRepository.openFoodFactsProvider,
      );
      final data = outcome.data;
      product = data is FoodProduct ? data : null;
      failure =
          outcome.failure ??
          (data == null
              ? const LookupFailure(
                  LookupFailureType.unknown,
                  message: 'The cached product response could not be decoded.',
                )
              : null);
      isCached = outcome.isCached;
      isStale = outcome.isStale;
      fetchedAt = outcome.fetchedAt;
    } else {
      try {
        final response = await _client.getProductResponse(normalizedBarcode);
        if (response == null) {
          return const LookupOutcome(
            failure: LookupFailure(
              LookupFailureType.cacheMiss,
              message: 'No matching product was found.',
            ),
          );
        }
        product = FoodProduct.fromJson(response);
        failure = null;
        isCached = false;
        isStale = false;
        fetchedAt = DateTime.now();
      } on LookupFailure catch (error) {
        return LookupOutcome(failure: error);
      } on FormatException catch (error) {
        return LookupOutcome(
          failure: LookupFailure(
            LookupFailureType.unknown,
            message: error.message,
          ),
        );
      } on TypeError catch (error) {
        return LookupOutcome(
          failure: LookupFailure(
            LookupFailureType.unknown,
            message: error.toString(),
          ),
        );
      }
    }
    if (product == null) {
      return LookupOutcome(
        failure:
            failure ??
            const LookupFailure(
              LookupFailureType.unknown,
              message: 'The product response could not be decoded.',
            ),
        isCached: isCached,
        isStale: isStale,
        fetchedAt: fetchedAt,
      );
    }

    return LookupOutcome(
      data: LookupResult(
        barcode: normalizedBarcode,
        type: LookupType.product,
        data: product,
        sourceName: 'Open Food Facts',
        sourceUrl: 'https://world.openfoodfacts.org/product/$normalizedBarcode',
        sourceType: 'database',
        licence: 'Database ODbL 1.0; contents DBCL 1.0',
      ),
      failure: failure,
      isCached: isCached,
      isStale: isStale,
      fetchedAt: fetchedAt,
    );
  }

  Future<LookupOutcome> lookupBarcode(String barcode) => lookup(barcode);
}
