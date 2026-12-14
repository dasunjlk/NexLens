class Offer {
  const Offer({
    required this.storeName,
    required this.price,
    required this.currency,
    required this.productUrl,
    this.sourceIdentifier,
  });

  final String storeName;
  final double price;
  final String currency;
  final String productUrl;
  final String? sourceIdentifier;
}
