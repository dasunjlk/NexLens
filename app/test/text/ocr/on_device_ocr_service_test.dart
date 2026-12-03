import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:nexlens/features/text/ocr/services/on_device_ocr_service.dart';

void main() {
  late Directory imageDirectory;
  late File imageFile;

  setUp(() async {
    imageDirectory = await Directory.systemTemp.createTemp('nexlens-ocr-');
    imageFile = File('${imageDirectory.path}/image.png');
    await imageFile.writeAsBytes([0]);
  });

  tearDown(() async {
    await imageDirectory.delete(recursive: true);
  });

  test('recognizes text, blocks, lines, region boxes, and languages', () async {
    final recognizer = FakeTextRecognizer(
      RecognizedText(
        text: 'NexLens\nOCR',
        blocks: [
          TextBlock(
            text: 'NexLens OCR',
            lines: [_line('NexLens'), _line('OCR')],
            boundingBox: const Rect.fromLTWH(10, 20, 120, 40),
            recognizedLanguages: const ['en', 'en'],
            cornerPoints: const [],
          ),
        ],
      ),
    );
    final service = OnDeviceOCRService(recognizer: recognizer);

    final result = await service.recognizeText(imageFile.path);

    expect(recognizer.processedImage?.filePath, imageFile.path);
    expect(result.text, 'NexLens\nOCR');
    expect(result.blocks, ['NexLens OCR']);
    expect(result.lines, ['NexLens', 'OCR']);
    expect(result.regionBoxes, [const Rect.fromLTWH(10, 20, 120, 40)]);
    expect(result.detectedLanguages, ['en']);

    await service.dispose();
    expect(recognizer.closeCount, 1);
  });

  test('returns an empty result when no text is detected', () async {
    final recognizer = FakeTextRecognizer(
      RecognizedText(text: '', blocks: const []),
    );
    final service = OnDeviceOCRService(recognizer: recognizer);

    final result = await service.recognizeText(imageFile.path);

    expect(result.text, isEmpty);
    expect(result.blocks, isEmpty);
    expect(result.lines, isEmpty);
    expect(result.regionBoxes, isEmpty);
    expect(result.detectedLanguages, isEmpty);
  });

  test('rejects a missing image path before calling ML Kit', () async {
    final recognizer = FakeTextRecognizer(
      RecognizedText(text: '', blocks: const []),
    );
    final service = OnDeviceOCRService(recognizer: recognizer);

    await expectLater(
      service.recognizeText('${imageDirectory.path}/missing.png'),
      throwsArgumentError,
    );
    expect(recognizer.processedImage, isNull);
  });

  test('surfaces recognition failures as OCR exceptions', () async {
    final recognizer = FakeTextRecognizer(
      RecognizedText(text: '', blocks: const []),
      failure: StateError('recognizer failed'),
    );
    final service = OnDeviceOCRService(recognizer: recognizer);

    await expectLater(
      service.recognizeText(imageFile.path),
      throwsA(isA<OnDeviceOCRException>()),
    );
  });
}

class FakeTextRecognizer extends TextRecognizer {
  FakeTextRecognizer(this.result, {this.failure});

  final RecognizedText result;
  final Object? failure;
  InputImage? processedImage;
  int closeCount = 0;

  @override
  Future<RecognizedText> processImage(InputImage inputImage) async {
    processedImage = inputImage;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return result;
  }

  @override
  Future<void> close() async {
    closeCount++;
  }
}

TextLine _line(String text) => TextLine(
  text: text,
  elements: const [],
  boundingBox: Rect.zero,
  recognizedLanguages: const [],
  cornerPoints: const <Point<int>>[],
  confidence: null,
  angle: null,
);
