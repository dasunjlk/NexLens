import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/ocr_result.dart';

class OnDeviceOCRService {
  OnDeviceOCRService({TextRecognizer? recognizer})
    : _recognizer = recognizer ?? TextRecognizer();

  final TextRecognizer _recognizer;

  Future<OCRResult> recognizeText(String imagePath) async {
    if (imagePath.trim().isEmpty || !await File(imagePath).exists()) {
      throw ArgumentError.value(imagePath, 'imagePath', 'Image file not found');
    }

    // ML Kit accepts file-backed images through InputImage.
    final inputImage = InputImage.fromFilePath(imagePath);

    try {
      final recognizedText = await _recognizer.processImage(inputImage);
      if (recognizedText.text.trim().isEmpty) {
        return OCRResult.empty();
      }

      final blocks = recognizedText.blocks
          .map((block) => block.text)
          .where((text) => text.trim().isNotEmpty)
          .toList(growable: false);
      final lines = recognizedText.blocks
          .expand((block) => block.lines)
          .map((line) => line.text)
          .where((text) => text.trim().isNotEmpty)
          .toList(growable: false);

      return OCRResult(text: recognizedText.text, blocks: blocks, lines: lines);
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(OnDeviceOCRException(error), stackTrace);
    }
  }

  Future<void> dispose() => _recognizer.close();
}

class OnDeviceOCRException implements Exception {
  const OnDeviceOCRException(this.cause);

  final Object cause;

  @override
  String toString() => 'On-device text recognition failed: $cause';
}
