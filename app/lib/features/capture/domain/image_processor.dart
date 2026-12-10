import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImageProcessor {
  /// Corrects EXIF orientation and resizes image to max 1920x1080 JPEG (~85% quality).
  static Future<File> process(
    String inputPath, {
    int maxDimension = 1920,
    int quality = 85,
    Directory? outputDirectory,
  }) async {
    final file = File(inputPath);
    if (!await file.exists()) {
      throw ArgumentError('Input image file does not exist at: $inputPath');
    }

    final bytes = await file.readAsBytes();
    img.Image? decodedImage = img.decodeImage(bytes);
    if (decodedImage == null) {
      throw Exception('Failed to decode captured image at: $inputPath');
    }

    // 1. Correct EXIF orientation
    decodedImage = img.bakeOrientation(decodedImage);

    // 2. Downscale to max 1920x1080 bounding box preserving aspect ratio
    if (decodedImage.width > maxDimension ||
        decodedImage.height > maxDimension) {
      if (decodedImage.width >= decodedImage.height) {
        decodedImage = img.copyResize(decodedImage, width: maxDimension);
      } else {
        decodedImage = img.copyResize(decodedImage, height: maxDimension);
      }
    }

    // 3. Compress to JPEG
    final compressedBytes = img.encodeJpg(decodedImage, quality: quality);

    final targetDir = outputDirectory ?? await getTemporaryDirectory();
    final outputPath = p.join(
      targetDir.path,
      'processed_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(compressedBytes);
    return outputFile;
  }
}
