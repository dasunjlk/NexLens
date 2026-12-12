/// A clean transcription and its ordered OCR metadata.
class TextDocument {
  TextDocument({
    required this.transcription,
    List<String> orderedBlocks = const [],
    List<String> detectedLanguages = const [],
  }) : orderedBlocks = List.unmodifiable(orderedBlocks),
       detectedLanguages = List.unmodifiable(detectedLanguages);

  /// The readable transcription of the OCR result.
  final String transcription;

  /// OCR blocks in their inferred document reading order.
  final List<String> orderedBlocks;

  /// Languages reported by the OCR engine.
  final List<String> detectedLanguages;
}
