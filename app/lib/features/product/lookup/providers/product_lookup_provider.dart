import '../clients/open_food_facts.dart';
import '../interfaces/lookup_provider.dart';
import '../models/food_product.dart';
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
  Future<LookupResult?> lookup(String barcode) async {
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) {
      return null;
    }

    final repository = cachedLookupRepository;
    final FoodProduct? product;
    if (repository != null) {
      final outcome = await repository.lookup(
        normalizedBarcode,
        CachedLookupRepository.openFoodFactsProvider,
      );
      final data = outcome.data;
      product = data is FoodProduct ? data : null;
    } else {
      product = await _client.getProductByBarcode(normalizedBarcode);
    }
    if (product == null) {
      return null;
    }

    return LookupResult(
      barcode: normalizedBarcode,
      type: LookupType.product,
      data: product,
      sourceName: 'Open Food Facts',
      sourceUrl: 'https://world.openfoodfacts.org/product/$normalizedBarcode',
      sourceType: 'database',
      licence: 'Database ODbL 1.0; contents DBCL 1.0',
    );
  }

  Future<LookupResult?> lookupBarcode(String barcode) => lookup(barcode);
}
