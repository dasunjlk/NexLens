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

  Map<String, Object?> toJson() => {
    'store_name': storeName,
    'price': price,
    'currency': currency,
    'product_url': productUrl,
    'source_identifier': sourceIdentifier,
  };

  factory Offer.fromJson(Map<String, Object?> json) {
    final storeName = json['store_name'];
    final price = json['price'];
    final currency = json['currency'];
    final productUrl = json['product_url'];
    final sourceIdentifier = json['source_identifier'];
    if (storeName is! String ||
        price is! num ||
        currency is! String ||
        productUrl is! String ||
        (sourceIdentifier != null && sourceIdentifier is! String)) {
      throw const FormatException('Invalid offer data.');
    }
    final parsedSourceIdentifier = sourceIdentifier is String
        ? sourceIdentifier
        : null;

    return Offer(
      storeName: storeName,
      price: price.toDouble(),
      currency: currency,
      productUrl: productUrl,
      sourceIdentifier: parsedSourceIdentifier,
    );
  }
}
