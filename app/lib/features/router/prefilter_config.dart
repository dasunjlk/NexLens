/// Externalized configuration for [DeterministicPrefilterRouter] (AGENTS.md).
class PrefilterConfig {
  PrefilterConfig({
    this.threshold = 0.5,
    this.validBarcodeConfidence = 0.95,
    this.invalidBarcodeConfidence = 0.35,
    this.ocrTextConfidence = 0.85,
    this.mathSymbolConfidence = 0.70,
    this.minTextChars = 12,
    this.minTextBlocks = 1,
    this.minMathChars = 3,
    this.mathSymbolRatioThreshold = 0.15,
    this.modelVersion = 'prefilter-v1',
  }) {
    _validateUnitInterval(threshold, 'threshold');
    _validateUnitInterval(validBarcodeConfidence, 'validBarcodeConfidence');
    _validateUnitInterval(invalidBarcodeConfidence, 'invalidBarcodeConfidence');
    _validateUnitInterval(ocrTextConfidence, 'ocrTextConfidence');
    _validateUnitInterval(mathSymbolConfidence, 'mathSymbolConfidence');
    _validateUnitInterval(mathSymbolRatioThreshold, 'mathSymbolRatioThreshold');
    if (minTextChars < 1) {
      throw ArgumentError.value(minTextChars, 'minTextChars', 'Must be >= 1');
    }
    if (minTextBlocks < 1) {
      throw ArgumentError.value(minTextBlocks, 'minTextBlocks', 'Must be >= 1');
    }
    if (minMathChars < 1) {
      throw ArgumentError.value(minMathChars, 'minMathChars', 'Must be >= 1');
    }
    if (modelVersion.trim().isEmpty) {
      throw ArgumentError.value(
        modelVersion,
        'modelVersion',
        'Must not be empty',
      );
    }
  }

  final double threshold;
  final double validBarcodeConfidence;
  final double invalidBarcodeConfidence;
  final double ocrTextConfidence;
  final double mathSymbolConfidence;
  final int minTextChars;
  final int minTextBlocks;
  final int minMathChars;
  final double mathSymbolRatioThreshold;
  final String modelVersion;

  static void _validateUnitInterval(double value, String name) {
    if (!value.isFinite || value < 0.0 || value > 1.0) {
      throw ArgumentError.value(value, name, 'Must be in [0.0, 1.0]');
    }
  }
}
