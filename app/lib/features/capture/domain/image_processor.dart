import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Quality issues detected during capture preprocessing (SRS FR-17).
enum ImageQualityIssue { lowLight, blurry, smallSubject }

/// Configurable thresholds for capture quality assessment (SRS FR-17).
class ImageQualityConfig {
  const ImageQualityConfig({
    this.minMeanLuminance = _defaultMinMeanLuminance,
    this.minLaplacianVariance = _defaultMinLaplacianVariance,
    this.minShortDimension = _defaultMinShortDimension,
    this.analysisMaxDimension = 320,
  });

  factory ImageQualityConfig.fromEnvironment() {
    const lumRaw = String.fromEnvironment('IMAGE_QUALITY_MIN_LUMINANCE');
    const blurRaw = String.fromEnvironment('IMAGE_QUALITY_MIN_LAPLACIAN_VAR');
    const dimRaw = String.fromEnvironment('IMAGE_QUALITY_MIN_DIMENSION');
    return ImageQualityConfig(
      minMeanLuminance: double.tryParse(lumRaw) ?? _defaultMinMeanLuminance,
      minLaplacianVariance:
          double.tryParse(blurRaw) ?? _defaultMinLaplacianVariance,
      minShortDimension: int.tryParse(dimRaw) ?? _defaultMinShortDimension,
    );
  }

  static const double _defaultMinMeanLuminance = 35.0;
  static const double _defaultMinLaplacianVariance = 60.0;
  static const int _defaultMinShortDimension = 200;

  /// Minimum acceptable mean luminance in [0, 255].
  final double minMeanLuminance;

  /// Minimum acceptable 3x3 Laplacian variance for sharpness.
  final double minLaplacianVariance;

  /// Minimum acceptable shorter side in pixels after orientation correction.
  final int minShortDimension;

  /// Maximum dimension used when downscaling for fast quality analysis.
  final int analysisMaxDimension;
}

/// Result of lightweight on-device image quality assessment (SRS FR-17).
class ImageQualityReport {
  const ImageQualityReport({
    required this.meanLuminance,
    required this.laplacianVariance,
    required this.width,
    required this.height,
    required this.issues,
  });

  final double meanLuminance;
  final double laplacianVariance;
  final int width;
  final int height;
  final List<ImageQualityIssue> issues;

  bool get isAcceptable => issues.isEmpty;

  String? get warningMessage {
    if (issues.isEmpty) return null;
    final reasons = <String>[
      if (issues.contains(ImageQualityIssue.lowLight)) 'too dark',
      if (issues.contains(ImageQualityIssue.blurry)) 'blurry',
      if (issues.contains(ImageQualityIssue.smallSubject)) 'too small',
    ];
    return 'Photo may be ${reasons.join(', ')}. Consider retaking for better results.';
  }
}

/// Combined output of image preprocessing and quality assessment.
class ProcessedCaptureResult {
  const ProcessedCaptureResult({required this.file, required this.quality});

  final File file;
  final ImageQualityReport quality;
}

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
    final result = await processWithQuality(
      inputPath,
      maxDimension: maxDimension,
      maxShortDimension: maxShortDimension,
      quality: quality,
      outputDirectory: outputDirectory,
    );
    return result.file;
  }

  /// Processes the image and evaluates luminance, blur, and resolution on a
  /// background isolate (SRS FR-17).
  static Future<ProcessedCaptureResult> processWithQuality(
    String inputPath, {
    int maxDimension = 1920,
    int maxShortDimension = 1080,
    int quality = 85,
    Directory? outputDirectory,
    ImageQualityConfig? qualityConfig,
  }) async {
    final file = File(inputPath);
    if (!await file.exists()) {
      throw ArgumentError('Input image file does not exist at: $inputPath');
    }

    final config = qualityConfig ?? ImageQualityConfig.fromEnvironment();
    final isolateOutput = await Isolate.run(
      () => _processInIsolate(
        inputPath: inputPath,
        maxDimension: maxDimension,
        maxShortDimension: maxShortDimension,
        quality: quality,
        qualityConfig: config,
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
    await outputFile.writeAsBytes(isolateOutput.bytes);
    return ProcessedCaptureResult(
      file: outputFile,
      quality: isolateOutput.quality,
    );
  }

  /// Evaluates image quality without writing a processed file.
  static Future<ImageQualityReport> assessQuality(
    String inputPath, {
    ImageQualityConfig? config,
  }) async {
    final file = File(inputPath);
    if (!await file.exists()) {
      throw ArgumentError('Input image file does not exist at: $inputPath');
    }
    final effectiveConfig = config ?? ImageQualityConfig.fromEnvironment();
    return Isolate.run(() {
      final bytes = File(inputPath).readAsBytesSync();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw Exception('Failed to decode captured image at: $inputPath');
      }
      return _evaluateQuality(img.bakeOrientation(decoded), effectiveConfig);
    });
  }

  static ({Uint8List bytes, ImageQualityReport quality}) _processInIsolate({
    required String inputPath,
    required int maxDimension,
    required int maxShortDimension,
    required int quality,
    required ImageQualityConfig qualityConfig,
  }) {
    final bytes = File(inputPath).readAsBytesSync();
    img.Image? decodedImage = img.decodeImage(bytes);
    if (decodedImage == null) {
      throw Exception('Failed to decode captured image at: $inputPath');
    }

    // 1. Correct EXIF orientation
    decodedImage = img.bakeOrientation(decodedImage);

    // 2. Assess image quality before resizing (SRS FR-17)
    final qualityReport = _evaluateQuality(decodedImage, qualityConfig);

    // 3. Fit within the configured landscape or portrait bounds.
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

    // 4. Compress to JPEG
    return (
      bytes: Uint8List.fromList(img.encodeJpg(decodedImage, quality: quality)),
      quality: qualityReport,
    );
  }

  static ImageQualityReport _evaluateQuality(
    img.Image image,
    ImageQualityConfig config,
  ) {
    final originalWidth = image.width;
    final originalHeight = image.height;
    final shortSide = math.min(originalWidth, originalHeight);

    var sample = image;
    final maxSide = math.max(originalWidth, originalHeight);
    if (maxSide > config.analysisMaxDimension) {
      if (originalWidth >= originalHeight) {
        sample = img.copyResize(sample, width: config.analysisMaxDimension);
      } else {
        sample = img.copyResize(sample, height: config.analysisMaxDimension);
      }
    }

    final w = sample.width;
    final h = sample.height;
    final luma = Float64List(w * h);
    var lumaSum = 0.0;

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final pixel = sample.getPixel(x, y);
        final yVal = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        luma[y * w + x] = yVal;
        lumaSum += yVal;
      }
    }

    final pixelCount = w * h;
    final meanLuminance = pixelCount > 0 ? lumaSum / pixelCount : 0.0;

    var laplacianVariance = 0.0;
    if (w >= 3 && h >= 3) {
      var lapSum = 0.0;
      var lapSqSum = 0.0;
      var count = 0;
      for (var y = 1; y < h - 1; y++) {
        final row = y * w;
        for (var x = 1; x < w - 1; x++) {
          final idx = row + x;
          final lap =
              luma[idx - w] +
              luma[idx + w] +
              luma[idx - 1] +
              luma[idx + 1] -
              4.0 * luma[idx];
          lapSum += lap;
          lapSqSum += lap * lap;
          count++;
        }
      }
      if (count > 0) {
        final meanLap = lapSum / count;
        laplacianVariance = math.max(
          0.0,
          (lapSqSum / count) - (meanLap * meanLap),
        );
      }
    }

    final issues = <ImageQualityIssue>[
      if (meanLuminance < config.minMeanLuminance) ImageQualityIssue.lowLight,
      if (laplacianVariance < config.minLaplacianVariance)
        ImageQualityIssue.blurry,
      if (shortSide < config.minShortDimension) ImageQualityIssue.smallSubject,
    ];

    return ImageQualityReport(
      meanLuminance: meanLuminance,
      laplacianVariance: laplacianVariance,
      width: originalWidth,
      height: originalHeight,
      issues: List.unmodifiable(issues),
    );
  }
}
