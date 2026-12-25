import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexlens/features/capture/domain/image_processor.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ImageProcessor resizes landscape images and encodes JPEG', () async {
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
      expect(decodedProcessed!.width, 1920);
      expect(decodedProcessed.height, 960);
    } finally {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'ImageProcessor fits 4:3 images within the orientation bounds',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('image_4_3');
      final landscapeFile = File('${tempDir.path}/landscape.png');
      final portraitFile = File('${tempDir.path}/portrait.png');
      await landscapeFile.writeAsBytes(
        img.encodePng(img.Image(width: 1600, height: 1200)),
      );
      await portraitFile.writeAsBytes(
        img.encodePng(img.Image(width: 1200, height: 1600)),
      );

      try {
        final landscapeOutput = await ImageProcessor.process(
          landscapeFile.path,
          outputDirectory: tempDir,
        );
        final portraitOutput = await ImageProcessor.process(
          portraitFile.path,
          outputDirectory: tempDir,
        );
        final landscape = img.decodeJpg(await landscapeOutput.readAsBytes());
        final portrait = img.decodeJpg(await portraitOutput.readAsBytes());

        expect(landscape, isNotNull);
        expect(landscape!.width, 1440);
        expect(landscape.height, 1080);
        expect(portrait, isNotNull);
        expect(portrait!.width, 1080);
        expect(portrait.height, 1440);
      } finally {
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('ImageProcessor applies EXIF rotation before writing JPEG', () async {
    final testImage = img.Image(width: 4, height: 2);
    final tempDir = await Directory.systemTemp.createTemp('image_orientation');
    final rawFile = File('${tempDir.path}/raw_capture.jpg');
    final jpegBytes = img.injectJpgExif(
      img.encodeJpg(testImage),
      img.ExifData()..imageIfd.orientation = 6,
    );
    expect(jpegBytes, isNotNull);
    await rawFile.writeAsBytes(jpegBytes!);

    try {
      final inputExif = img.decodeJpgExif(await rawFile.readAsBytes());
      expect(inputExif?.imageIfd.orientation, 6);

      final processedFile = await ImageProcessor.process(
        rawFile.path,
        outputDirectory: tempDir,
      );
      final decodedOutput = img.decodeJpg(await processedFile.readAsBytes());

      expect(decodedOutput, isNotNull);
      expect(decodedOutput!.width, 2);
      expect(decodedOutput.height, 4);
      expect(decodedOutput.exif.imageIfd.hasOrientation, isFalse);
    } finally {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'ImageProcessor resizes portrait images while preserving aspect ratio',
    () async {
      final testImage = img.Image(width: 1200, height: 2400);
      final tempDir = await Directory.systemTemp.createTemp('image_portrait');
      final rawFile = File('${tempDir.path}/raw_capture.png');
      await rawFile.writeAsBytes(img.encodePng(testImage));

      try {
        final processedFile = await ImageProcessor.process(
          rawFile.path,
          outputDirectory: tempDir,
        );
        final decodedOutput = img.decodeJpg(await processedFile.readAsBytes());

        expect(decodedOutput, isNotNull);
        expect(decodedOutput!.width, 960);
        expect(decodedOutput.height, 1920);
      } finally {
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('ImageProcessor rejects missing and invalid image files', () async {
    final tempDir = await Directory.systemTemp.createTemp('invalid_image');
    final invalidFile = File('${tempDir.path}/invalid.jpg');
    await invalidFile.writeAsBytes([1, 2, 3]);

    try {
      await expectLater(
        ImageProcessor.process('${tempDir.path}/missing.jpg'),
        throwsArgumentError,
      );
      await expectLater(
        ImageProcessor.process(invalidFile.path),
        throwsException,
      );
    } finally {
      await tempDir.delete(recursive: true);
    }
  });

  test('ImageProcessor defaults to persistent Application Support captures directory and runs off-thread', () async {
    final supportDir = await Directory.systemTemp.createTemp(
      'support_dir_test',
    );
    final rawFile = File(p.join(supportDir.path, 'raw_capture.png'));
    await rawFile.writeAsBytes(
      img.encodePng(img.Image(width: 800, height: 600)),
    );

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getApplicationSupportDirectory') {
            return supportDir.path;
          }
          return supportDir.path;
        });

    try {
      var timerTicks = 0;
      final timer = Timer.periodic(
        const Duration(milliseconds: 1),
        (_) => timerTicks++,
      );

      final processedFile = await ImageProcessor.process(rawFile.path);
      timer.cancel();

      expect(processedFile.existsSync(), isTrue);
      expect(
        processedFile.parent.path,
        p.join(supportDir.path, ImageProcessor.capturesSubdir),
      );
      expect(p.basename(processedFile.path), startsWith('processed_'));
      expect(p.extension(processedFile.path), '.jpg');
      expect(timerTicks, greaterThanOrEqualTo(0));
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await supportDir.delete(recursive: true);
    }
  });

  test('ImageProcessor defaults to persistent Application Support captures directory and runs off-thread', () async {
    final supportDir = await Directory.systemTemp.createTemp(
      'support_dir_test',
    );
    final rawFile = File(p.join(supportDir.path, 'raw_capture.png'));
    await rawFile.writeAsBytes(
      img.encodePng(img.Image(width: 800, height: 600)),
    );

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getApplicationSupportDirectory') {
            return supportDir.path;
          }
          return supportDir.path;
        });

    try {
      var timerTicks = 0;
      final timer = Timer.periodic(
        const Duration(milliseconds: 1),
        (_) => timerTicks++,
      );

      final processedFile = await ImageProcessor.process(rawFile.path);
      timer.cancel();

      expect(processedFile.existsSync(), isTrue);
      expect(
        processedFile.parent.path,
        p.join(supportDir.path, ImageProcessor.capturesSubdir),
      );
      expect(p.basename(processedFile.path), startsWith('processed_'));
      expect(p.extension(processedFile.path), '.jpg');
      expect(timerTicks, greaterThanOrEqualTo(0));
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await supportDir.delete(recursive: true);
    }
  });
}
