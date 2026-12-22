/// Converts ordered OCR blocks into readable transcription text.
class TranscriptionService {
  /// Combines [orderedBlocks], preserving block and line boundaries.
  ///
  /// [fallbackLines] and [fallbackText] are used when no blocks were supplied.
  String transcribe(
    List<String> orderedBlocks, {
    List<String> fallbackLines = const [],
    String? fallbackText,
  }) {
    final paragraphs = orderedBlocks
        .map(_normalizeBlock)
        .where((block) => block.isNotEmpty)
        .toList(growable: false);
    if (paragraphs.isNotEmpty) {
      return paragraphs.join('\n\n');
    }

    final lines = fallbackLines
        .map(_normalizeLine)
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (lines.isNotEmpty) {
      return lines.join('\n');
    }

    return _normalizeBlock(fallbackText ?? '');
  }

  String _normalizeBlock(String block) => block
      .split(RegExp(r'\r\n?|\n'))
      .map(_normalizeLine)
      .where((line) => line.isNotEmpty)
      .join('\n');

  String _normalizeLine(String line) =>
      line.replaceAll(RegExp(r'[ \t\f]+'), ' ').trim();
}
