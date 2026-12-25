import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImageProcessor {
  static const String capturesSubdir = 'captures';

  /// Returns the app-private persistent directory for processed captures.
  static Future<Directory> defaultOutputDirectory() async {
    final supportDir = await getApplicationSupportDirectory();
    final capturesDir = Directory(p.join(supportDir.path, capturesSubdir));
    if (!await capturesDir.exists()) {
      await capturesDir.create(recursive: true);
    }
    return capturesDir;
  }

  /// Corrects EXIF orientation and resizes image to max 1920x1080 JPEG (~85% quality)
  /// on a background isolate, persisting output in app-private storage by default.
  static Future<File> process(
    String inputPath, {
    int maxDimension = 1920,
    int maxShortDimension = 1080,
    int quality = 85,
    Directory? outputDirectory,
  }) async {
    final file = File(inputPath);
    if (!await file.exists()) {
      throw ArgumentError('Input image file does not exist at: $inputPath');
    }

    final compressedBytes = await Isolate.run(
      () => _processInIsolate(
        inputPath: inputPath,
        maxDimension: maxDimension,
        maxShortDimension: maxShortDimension,
        quality: quality,
      ),
    );

    final targetDir = outputDirectory ?? await defaultOutputDirectory();
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final outputPath = p.join(
      targetDir.path,
      'processed_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(compressedBytes);
    return outputFile;
  }

  static Uint8List _processInIsolate({
    required String inputPath,
    required int maxDimension,
    required int maxShortDimension,
    required int quality,
  }) {
    final bytes = File(inputPath).readAsBytesSync();
    img.Image? decodedImage = img.decodeImage(bytes);
    if (decodedImage == null) {
      throw Exception('Failed to decode captured image at: $inputPath');
    }

    // 1. Correct EXIF orientation
    decodedImage = img.bakeOrientation(decodedImage);

    // 2. Fit within the configured landscape or portrait bounds.
    final isLandscape = decodedImage.width >= decodedImage.height;
    final maxWidth = isLandscape ? maxDimension : maxShortDimension;
    final maxHeight = isLandscape ? maxShortDimension : maxDimension;
    final widthScale = maxWidth / decodedImage.width;
    final heightScale = maxHeight / decodedImage.height;

    if (widthScale < 1 || heightScale < 1) {
      if (widthScale <= heightScale) {
        decodedImage = img.copyResize(decodedImage, width: maxWidth);
      } else {
        decodedImage = img.copyResize(decodedImage, height: maxHeight);
      }
    }

    // 3. Compress to JPEG
    return Uint8List.fromList(img.encodeJpg(decodedImage, quality: quality));
  }
}
