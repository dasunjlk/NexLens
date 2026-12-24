/// Converts ordered OCR blocks into readable transcription text.
class TranscriptionService {
  static final RegExp _lineBreakPattern = RegExp(r'\r\n?|\n');
  static final RegExp _whitespacePattern = RegExp(r'[ \t\f]+');
  static final RegExp _listOrBulletPattern = RegExp(
    r'^(?:[-*•▪◦‣]|\d+[.)]|\([a-zA-Z0-9]+\))\s+',
  );
  static final RegExp _headingPattern = RegExp(
    r'^(?:#{1,6}\s+|[A-Z0-9 .:-]{3,40}:)$',
  );
  static final RegExp _softHyphenEndPattern = RegExp(r'[\w]-$');
  static final RegExp _startsLowerPattern = RegExp(r'^[a-z]');

  /// Combines [orderedBlocks], reflowing wrapped lines within paragraphs.
  ///
  /// [fallbackLines] and [fallbackText] are used when no blocks were supplied.
  String transcribe(
    List<String> orderedBlocks, {
    List<String> fallbackLines = const [],
    String? fallbackText,
  }) {
    final paragraphs = orderedBlocks
        .map(_reflowBlock)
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
      return _reflowLines(lines);
    }

    return _reflowBlock(fallbackText ?? '');
  }

  String _reflowBlock(String block) {
    final rawLines = block
        .split(_lineBreakPattern)
        .map(_normalizeLine)
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (rawLines.isEmpty) {
      return '';
    }
    return _reflowLines(rawLines);
  }

  String _reflowLines(List<String> lines) {
    final segments = <String>[];

    for (var i = 0; i < lines.length; i++) {
      final current = lines[i];
      if (segments.isEmpty) {
        segments.add(current);
        continue;
      }

      final previous = segments.last;
      final keepSeparate =
          _isStructuralLine(previous) || _isStructuralLine(current);

      if (keepSeparate) {
        segments.add(current);
      } else if (_softHyphenEndPattern.hasMatch(previous) &&
          _startsLowerPattern.hasMatch(current)) {
        final trimmedPrev = previous.substring(0, previous.length - 1);
        segments[segments.length - 1] = '$trimmedPrev$current';
      } else {
        segments[segments.length - 1] = '$previous $current';
      }
    }

    return segments.join('\n');
  }

  bool _isStructuralLine(String line) {
    if (line.contains('|') && line.indexOf('|') != line.lastIndexOf('|')) {
      return true;
    }
    return _listOrBulletPattern.hasMatch(line) ||
        _headingPattern.hasMatch(line);
  }

  String _normalizeLine(String line) =>
      line.replaceAll(_whitespacePattern, ' ').trim();
}
