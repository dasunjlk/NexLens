import '../models/offer_result.dart';
import '../providers/offer_provider.dart';

class OfferEnrichmentService {
  const OfferEnrichmentService({required this.provider});

  final OfferProvider provider;

  Future<OfferResult> fetchOffers(String productIdentifier) async {
    try {
      return await provider.fetchOffers(productIdentifier);
    } on Exception catch (error) {
      return OfferResult.unavailable(message: error.toString());
    }
  }
}
