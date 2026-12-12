/// A plain-language explanation returned by the Gemini backend integration.
class ExplanationResult {
  const ExplanationResult({required this.explanation});

  /// The generated explanation text.
  final String explanation;
}
