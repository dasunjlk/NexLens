import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexlens/features/capture/domain/image_processor.dart';
import 'package:nexlens/features/capture/providers/capture_provider.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'capture without an initialized camera fails and resets capture state',
    () async {
      final originalPlatform = CameraPlatform.instance;
      CameraPlatform.instance = _NoCameraPlatform();
      final container = ProviderContainer();
      final notifier = container.read(captureProvider.notifier);

      try {
        await expectLater(
          notifier.takePicture(),
          throwsA(isA<CaptureException>()),
        );
        await Future<void>.delayed(Duration.zero);

        final state = container.read(captureProvider);
        expect(state.isCapturing, isFalse);
        expect(state.capturedImagePath, isNull);
        expect(state.cameraError, isNotNull);
      } finally {
        container.dispose();
        CameraPlatform.instance = originalPlatform;
      }
    },
  );

  test('CaptureNotifier disposes camera on background and re-initializes on resume', () async {
    final originalPlatform = CameraPlatform.instance;
    final fakePlatform = _FakeCameraPlatform();
    CameraPlatform.instance = fakePlatform;
    final container = ProviderContainer();
    final notifier = container.read(captureProvider.notifier);

    try {
      await _pumpEventQueue();
      var state = container.read(captureProvider);
      expect(state.isCameraInitialized, isTrue);
      expect(state.controller, isNotNull);
      expect(fakePlatform.createCount, 1);
      expect(fakePlatform.disposeCount, 0);

      notifier.didChangeAppLifecycleState(AppLifecycleState.paused);
      await _pumpEventQueue();
      state = container.read(captureProvider);
      expect(state.isCameraInitialized, isFalse);
      expect(state.controller, isNull);
      expect(state.isFlashOn, isFalse);
      expect(fakePlatform.disposeCount, 1);

      // Duplicate background events while already paused should not re-dispose.
      notifier.didChangeAppLifecycleState(AppLifecycleState.hidden);
      await _pumpEventQueue();
      expect(fakePlatform.disposeCount, 1);

      notifier.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await _pumpEventQueue();
      state = container.read(captureProvider);
      expect(state.isCameraInitialized, isTrue);
      expect(state.controller, isNotNull);
      expect(fakePlatform.createCount, 2);
    } finally {
      container.dispose();
      await _pumpEventQueue();
      CameraPlatform.instance = originalPlatform;
    }
  });

  test('takePicture records qualityWarning on dark/blurry capture and clearQualityWarning clears it', () async {
    final originalPlatform = CameraPlatform.instance;
    CameraPlatform.instance = _NoCameraPlatform();
    final supportDir = await Directory.systemTemp.createTemp('capture_quality');
    final darkFile = File(p.join(supportDir.path, 'dark.png'));
    final darkImage = img.Image(width: 400, height: 300);
    img.fill(darkImage, color: img.ColorRgb8(5, 5, 5));
    await darkFile.writeAsBytes(img.encodePng(darkImage));

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getApplicationSupportDirectory') {
            return supportDir.path;
          }
          return supportDir.path;
        });

    final container = ProviderContainer();
    final notifier = container.read(captureProvider.notifier);

    try {
      final path = await notifier.takePicture(darkFile.path);
      expect(File(path).existsSync(), isTrue);

      final state = container.read(captureProvider);
      expect(state.qualityWarning, isNotNull);
      expect(
        state.qualityWarning!.issues,
        contains(ImageQualityIssue.lowLight),
      );

      notifier.clearQualityWarning();
      expect(container.read(captureProvider).qualityWarning, isNull);
    } finally {
      container.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await supportDir.delete(recursive: true);
      CameraPlatform.instance = originalPlatform;
    }
  });

  test('pickFromGallery returns null when cancelled and processes selected image without deleting source', () async {
    final originalPlatform = CameraPlatform.instance;
    CameraPlatform.instance = _NoCameraPlatform();

    final supportDir = await Directory.systemTemp.createTemp(
      'gallery_support_test',
    );
    final sourceFile = File(p.join(supportDir.path, 'gallery_photo.png'));
    await sourceFile.writeAsBytes(
      img.encodePng(img.Image(width: 640, height: 480)),
    );

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getApplicationSupportDirectory') {
            return supportDir.path;
          }
          return supportDir.path;
        });

    String? nextPickedPath;
    final container = ProviderContainer(
      overrides: [
        galleryImagePickerProvider.overrideWithValue(
          () async => nextPickedPath,
        ),
      ],
    );
    final notifier = container.read(captureProvider.notifier);

    try {
      // 1. User cancels gallery picker.
      final cancelledPath = await notifier.pickFromGallery();
      expect(cancelledPath, isNull);
      expect(container.read(captureProvider).capturedImagePath, isNull);

      // 2. User picks a valid image.
      nextPickedPath = sourceFile.path;
      final processedPath = await notifier.pickFromGallery();
      expect(processedPath, isNotNull);
      expect(File(processedPath!).existsSync(), isTrue);
      expect(
        File(processedPath).parent.path,
        p.join(supportDir.path, ImageProcessor.capturesSubdir),
      );
      expect(sourceFile.existsSync(), isTrue);
      expect(container.read(captureProvider).capturedImagePath, processedPath);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      container.dispose();
      await _pumpEventQueue();
      CameraPlatform.instance = originalPlatform;
      await supportDir.delete(recursive: true);
    }
  });

  test('pickFromGallery returns null when cancelled and processes selected image without deleting source', () async {
    final originalPlatform = CameraPlatform.instance;
    CameraPlatform.instance = _NoCameraPlatform();

    final supportDir = await Directory.systemTemp.createTemp(
      'gallery_support_test',
    );
    final sourceFile = File(p.join(supportDir.path, 'gallery_photo.png'));
    await sourceFile.writeAsBytes(
      img.encodePng(img.Image(width: 640, height: 480)),
    );

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getApplicationSupportDirectory') {
            return supportDir.path;
          }
          return supportDir.path;
        });

    String? nextPickedPath;
    final container = ProviderContainer(
      overrides: [
        galleryImagePickerProvider.overrideWithValue(
          () async => nextPickedPath,
        ),
      ],
    );
    final notifier = container.read(captureProvider.notifier);

    try {
      // 1. User cancels gallery picker.
      final cancelledPath = await notifier.pickFromGallery();
      expect(cancelledPath, isNull);
      expect(container.read(captureProvider).capturedImagePath, isNull);

      // 2. User picks a valid image.
      nextPickedPath = sourceFile.path;
      final processedPath = await notifier.pickFromGallery();
      expect(processedPath, isNotNull);
      expect(File(processedPath!).existsSync(), isTrue);
      expect(
        File(processedPath).parent.path,
        p.join(supportDir.path, ImageProcessor.capturesSubdir),
      );
      expect(sourceFile.existsSync(), isTrue);
      expect(container.read(captureProvider).capturedImagePath, processedPath);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      container.dispose();
      await _pumpEventQueue();
      CameraPlatform.instance = originalPlatform;
      await supportDir.delete(recursive: true);
    }
  });
}

Future<void> _pumpEventQueue() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _NoCameraPlatform extends CameraPlatform {
  @override
  Future<List<CameraDescription>> availableCameras() async => [];
}

class _FakeCameraPlatform extends CameraPlatform {
  int createCount = 0;
  int disposeCount = 0;
  int _nextId = 1;

  final _initializedController =
      StreamController<CameraInitializedEvent>.broadcast();
  final _closingController = StreamController<CameraClosingEvent>.broadcast();
  final _errorController = StreamController<CameraErrorEvent>.broadcast();
  final _orientationController =
      StreamController<DeviceOrientationChangedEvent>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'back',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings? mediaSettings,
  ) async {
    createCount++;
    return _nextId++;
  }

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    _initializedController.add(
      CameraInitializedEvent(
        cameraId,
        1920,
        1080,
        ExposureMode.auto,
        true,
        FocusMode.auto,
        true,
      ),
    );
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      _initializedController.stream.where((e) => e.cameraId == cameraId);

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      _closingController.stream.where((e) => e.cameraId == cameraId);

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      _errorController.stream.where((e) => e.cameraId == cameraId);

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      _orientationController.stream;

  @override
  Future<void> dispose(int cameraId) async {
    disposeCount++;
  }
}
