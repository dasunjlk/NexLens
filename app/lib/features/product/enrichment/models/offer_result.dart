import 'offer.dart';

class OfferResult {
  OfferResult({
    required List<Offer> offers,
    required this.success,
    this.message,
  }) : offers = List.unmodifiable(offers);

  factory OfferResult.successful({required List<Offer> offers}) =>
      OfferResult(offers: offers, success: true);

  factory OfferResult.unavailable({required String message}) =>
      OfferResult(offers: const [], success: false, message: message);

  final List<Offer> offers;
  final bool success;
  final String? message;
}
