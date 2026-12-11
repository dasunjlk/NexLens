class FoodProduct {
  final String? name;
  final String? brand;
  final String? imageUrl;
  final String? ingredients;
  final Map<String, dynamic>? nutrition;

  const FoodProduct({
    this.name,
    this.brand,
    this.imageUrl,
    this.ingredients,
    this.nutrition,
  });

  factory FoodProduct.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>? ?? {};
    final nutriments = product['nutriments'];

    return FoodProduct(
      name: product['product_name'] as String?,
      brand: product['brands'] as String?,
      imageUrl: product['image_url'] as String?,
      ingredients: product['ingredients_text'] as String?,
      nutrition: nutriments is Map<String, dynamic>
          ? Map<String, dynamic>.unmodifiable(nutriments)
          : null,
    );
  }
}
