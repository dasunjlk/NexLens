/// Converts ordered OCR blocks into readable transcription text.
class TranscriptionService {
  static final RegExp _lineBreakPattern = RegExp(r'\r\n?|\n');
  static final RegExp _whitespacePattern = RegExp(r'[ \t\f]+');
  static final RegExp _softHyphenEndPattern = RegExp(r'[\w]-$');
  static final RegExp _startsLowerPattern = RegExp(r'^[a-z]');
  static final RegExp _structuredLinePattern = RegExp(
    r'^(?:[-*•]\s+|\d+[.)]\s+|\|)',
  );

  /// Combines [orderedBlocks], preserving line and block boundaries while
  /// joining soft-hyphenated line wraps.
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
      return _joinLines(lines);
    }

    return _normalizeBlock(fallbackText ?? '');
  }

  String _normalizeBlock(String block) {
    final lines = block
        .split(_lineBreakPattern)
        .map(_normalizeLine)
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return '';
    }
    return _joinLines(lines);
  }

  String _joinLines(List<String> lines) {
    final segments = <String>[];

    for (final line in lines) {
      if (segments.isEmpty) {
        segments.add(line);
        continue;
      }

      final previous = segments.last;
      if (_structuredLinePattern.hasMatch(previous) ||
          _structuredLinePattern.hasMatch(line)) {
        segments.add(line);
      } else if (_softHyphenEndPattern.hasMatch(previous) &&
          _startsLowerPattern.hasMatch(line)) {
        final trimmedPrev = previous.substring(0, previous.length - 1);
        segments[segments.length - 1] = '$trimmedPrev$line';
      } else {
        segments[segments.length - 1] = '$previous $line';
      }
    }

    return segments.join('\n');
  }

  String _normalizeLine(String line) =>
      line.replaceAll(_whitespacePattern, ' ').trim();
}
