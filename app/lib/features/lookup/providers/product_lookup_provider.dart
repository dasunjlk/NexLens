import '../../product/lookup/clients/open_food_facts.dart';
import '../../product/lookup/models/food_product.dart';
import '../interfaces/lookup_provider.dart';
import '../models/lookup_result.dart';
import '../models/lookup_type.dart';

/// Resolves product barcodes through Open Food Facts.
class ProductLookupProvider implements LookupProvider {
  ProductLookupProvider({
    OpenFoodFactsClient? client,
    OpenFoodFactsClient? openFoodFactsClient,
  }) : _client = client ?? openFoodFactsClient ?? OpenFoodFactsClient();

  final OpenFoodFactsClient _client;

  @override
  Future<LookupResult?> lookup(String barcode) async {
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) {
      return null;
    }

    final FoodProduct? product = await _client.getProductByBarcode(
      normalizedBarcode,
    );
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
