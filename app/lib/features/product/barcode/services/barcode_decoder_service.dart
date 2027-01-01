import 'dart:io';

import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image/image.dart' as img;

import '../models/barcode_results.dart';
import '../validators/checksum_validator.dart';

typedef BarcodeImagePreprocessor = Future<File?> Function(InputImage image);

/// Decodes all ML Kit barcode formats and validates retail checksums.
class BarcodeDecoderService {
  final BarcodeScanner scanner;
  final ChecksumValidator _validator = ChecksumValidator();
  final BarcodeImagePreprocessor _preprocess;

  BarcodeDecoderService({
    BarcodeScanner? scanner,
    BarcodeImagePreprocessor? preprocess,
  }) : scanner = scanner ?? BarcodeScanner(formats: const [BarcodeFormat.all]),
       _preprocess = preprocess ?? _preprocessImage;

  Future<List<BarcodeResult>> decode(InputImage image) async {
    var results = (await scanner.processImage(image)).map(_toResult).toList();
    if (!results.any((result) => result.isValid)) {
      final preprocessedFile = await _preprocess(image);
      if (preprocessedFile != null) {
        try {
          final retried = (await scanner.processImage(
            InputImage.fromFilePath(preprocessedFile.path),
          )).map(_toResult).toList();
          if (retried.isNotEmpty) {
            results = retried;
          }
        } finally {
          if (await preprocessedFile.exists()) {
            await preprocessedFile.delete();
          }
        }
      }
    }

    return results;
  }

  BarcodeResult _toResult(Barcode barcode) {
    final value = barcode.rawValue ?? '';
    final format = barcode.format.name;
    final category = _categoryFor(barcode, value);
    final isValid = switch (category) {
      BarcodeCategory.retail => _validator.validateRetail(value, format),
      BarcodeCategory.publication =>
        _validator.validateISBN10(value) || _validator.validateISBN13(value),
      BarcodeCategory.qr || BarcodeCategory.other => value.trim().isNotEmpty,
    };

    return BarcodeResult(
      value: value,
      format: format,
      isValid: isValid,
      category: category,
      payloadType: barcode.type.name,
    );
  }

  BarcodeCategory _categoryFor(Barcode barcode, String value) {
    final format = barcode.format;
    if (format == BarcodeFormat.qrCode) {
      return BarcodeCategory.qr;
    }
    if (barcode.type.name == 'isbn' ||
        (format == BarcodeFormat.ean13 &&
            (value.startsWith('978') || value.startsWith('979')))) {
      return BarcodeCategory.publication;
    }
    if (format == BarcodeFormat.ean13 ||
        format == BarcodeFormat.ean8 ||
        format == BarcodeFormat.upca ||
        format == BarcodeFormat.upce) {
      return BarcodeCategory.retail;
    }
    return BarcodeCategory.other;
  }

  Future<void> dispose() async {
    await scanner.close();
  }
}

Future<File?> _preprocessImage(InputImage image) async {
  final imagePath = image.filePath;
  if (imagePath == null) {
    return null;
  }

  final sourceBytes = await File(imagePath).readAsBytes();
  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    return null;
  }

  final grayscale = img.grayscale(decoded);
  final contrasted = img.adjustColor(grayscale, contrast: 1.35);
  _applyAdaptiveThreshold(contrasted);

  final output = File(
    '${Directory.systemTemp.path}/nexlens-barcode-${DateTime.now().microsecondsSinceEpoch}.png',
  );
  var outputWritten = false;
  try {
    await output.writeAsBytes(img.encodePng(contrasted));
    outputWritten = true;
    return output;
  } finally {
    if (!outputWritten && await output.exists()) {
      await output.delete();
    }
  }
}

void _applyAdaptiveThreshold(img.Image image) {
  const tileSize = 32;
  for (var tileY = 0; tileY < image.height; tileY += tileSize) {
    for (var tileX = 0; tileX < image.width; tileX += tileSize) {
      final right = (tileX + tileSize).clamp(0, image.width);
      final bottom = (tileY + tileSize).clamp(0, image.height);
      var luminanceSum = 0.0;
      var pixelCount = 0;
      for (var y = tileY; y < bottom; y++) {
        for (var x = tileX; x < right; x++) {
          luminanceSum += image.getPixel(x, y).r.toDouble();
          pixelCount++;
        }
      }

      final threshold = (luminanceSum / pixelCount - 8).clamp(0, 255);
      for (var y = tileY; y < bottom; y++) {
        for (var x = tileX; x < right; x++) {
          final value = image.getPixel(x, y).r >= threshold ? 255 : 0;
          image.setPixelRgb(x, y, value, value, value);
        }
      }
    }
  }
}
