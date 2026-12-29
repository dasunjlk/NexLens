import 'dart:ui';

class OCRResult {
  OCRResult({
    required this.text,
    List<String> blocks = const [],
    List<String> lines = const [],
    List<Rect> regionBoxes = const [],
    List<String> detectedLanguages = const [],
    this.isHandwritingDetected = false,
  }) : blocks = List.unmodifiable(blocks),
       lines = List.unmodifiable(lines),
       regionBoxes = List.unmodifiable(regionBoxes),
       detectedLanguages = List.unmodifiable(detectedLanguages);

  factory OCRResult.empty() => OCRResult(text: '');

  final String text;
  final List<String> blocks;
  final List<String> lines;
  final List<Rect> regionBoxes;
  final List<String> detectedLanguages;
  final bool isHandwritingDetected;
}
