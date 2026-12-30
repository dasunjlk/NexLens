class FoodRecognitionResult {
  const FoodRecognitionResult({
    required this.dishName,
    required this.confidence,
    this.ingredients = const [],
    this.dietaryNotes = const [],
    this.recipe = '',
    this.warnings = const [],
    this.isEstimateOnly = true,
  });

  final String dishName;
  final double confidence;
  final List<String> ingredients;
  final List<String> dietaryNotes;
  final String recipe;
  final List<String> warnings;
  final bool isEstimateOnly;

  factory FoodRecognitionResult.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'] is Map<String, dynamic>
        ? json['payload'] as Map<String, dynamic>
        : json;
    final rawDish =
        (payload['dish_name'] ?? json['label'] ?? json['entity'] ?? '')
            .toString();
    final rawConfidence = json['confidence'] ?? payload['confidence'] ?? 0.0;
    final confidence = rawConfidence is num
        ? rawConfidence.toDouble().clamp(0.0, 1.0)
        : (double.tryParse(rawConfidence.toString()) ?? 0.0).clamp(0.0, 1.0);
    final rawRecipe = payload['recipe'] ?? json['recipe'] ?? '';

    List<String> readStringList(dynamic value) {
      if (value is! List) return const [];
      return value
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    return FoodRecognitionResult(
      dishName: rawDish,
      confidence: confidence,
      ingredients: readStringList(payload['ingredients']),
      dietaryNotes: readStringList(payload['dietary_notes']),
      recipe: rawRecipe.toString().trim(),
      warnings: readStringList(json['warnings'] ?? payload['warnings']),
      isEstimateOnly: payload['is_estimate_only'] is bool
          ? payload['is_estimate_only'] as bool
          : true,
    );
  }
}
