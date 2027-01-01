class FloraFaunaRecognitionResult {
  const FloraFaunaRecognitionResult({
    required this.commonName,
    required this.confidence,
    this.scientificName = '',
    this.category = 'unknown',
    this.habitat = '',
    this.conservationNotes = const [],
    this.safetyNotes = const [],
    this.warnings = const [],
    this.isEstimateOnly = true,
  });

  final String commonName;
  final double confidence;
  final String scientificName;
  final String category;
  final String habitat;
  final List<String> conservationNotes;
  final List<String> safetyNotes;
  final List<String> warnings;
  final bool isEstimateOnly;

  factory FloraFaunaRecognitionResult.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'] is Map<String, dynamic>
        ? json['payload'] as Map<String, dynamic>
        : json;
    final rawCommon =
        (payload['common_name'] ?? json['entity'] ?? json['label'] ?? '')
            .toString();
    final rawConfidence = json['confidence'] ?? payload['confidence'] ?? 0.0;
    final confidence = rawConfidence is num
        ? rawConfidence.toDouble().clamp(0.0, 1.0)
        : (double.tryParse(rawConfidence.toString()) ?? 0.0).clamp(0.0, 1.0);

    List<String> readStringList(dynamic value) {
      if (value is! List) return const [];
      return value
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    return FloraFaunaRecognitionResult(
      commonName: rawCommon.trim(),
      confidence: confidence,
      scientificName: (payload['scientific_name'] ?? '').toString().trim(),
      category: (payload['category'] ?? 'unknown').toString().trim(),
      habitat: (payload['habitat'] ?? '').toString().trim(),
      conservationNotes: readStringList(payload['conservation_notes']),
      safetyNotes: readStringList(payload['safety_notes']),
      warnings: readStringList(json['warnings'] ?? payload['warnings']),
      isEstimateOnly: payload['is_estimate_only'] is bool
          ? payload['is_estimate_only'] as bool
          : true,
    );
  }
}
