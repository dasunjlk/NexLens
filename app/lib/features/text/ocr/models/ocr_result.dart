class OCRResult {
  OCRResult({
    required this.text,
    List<String> blocks = const [],
    List<String> lines = const [],
  }) : blocks = List.unmodifiable(blocks),
       lines = List.unmodifiable(lines);

  factory OCRResult.empty() => OCRResult(text: '');

  final String text;
  final List<String> blocks;
  final List<String> lines;
}
