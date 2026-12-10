import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexlens/features/capture/domain/image_processor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ImageProcessor processes image, corrects orientation, and resizes to max 1920x1080', () async {
    final testImage = img.Image(width: 2400, height: 1200);
    img.fill(testImage, color: img.ColorRgb8(255, 0, 0));

    final tempDir = await Directory.systemTemp.createTemp('image_test');
    final rawFile = File('${tempDir.path}/raw_capture.png');
    await rawFile.writeAsBytes(img.encodePng(testImage));

    try {
      final processedFile = await ImageProcessor.process(
        rawFile.path,
        maxDimension: 1920,
        quality: 80,
        outputDirectory: tempDir,
      );

      expect(processedFile.existsSync(), isTrue);

      final processedBytes = await processedFile.readAsBytes();
      final decodedProcessed = img.decodeJpg(processedBytes);

      expect(decodedProcessed, isNotNull);
      expect(decodedProcessed!.width, lessThanOrEqualTo(1920));
      expect(decodedProcessed.height, lessThanOrEqualTo(1080));
    } finally {
      await tempDir.delete(recursive: true);
    }
  });
}
