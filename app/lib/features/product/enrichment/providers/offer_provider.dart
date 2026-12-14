import '../models/offer_result.dart';

abstract interface class OfferProvider {
  Future<OfferResult> fetchOffers(String productIdentifier);
}
