import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/capture_mode.dart';
import '../domain/image_processor.dart';

typedef GalleryImagePicker = Future<String?> Function();

final galleryImagePickerProvider = Provider<GalleryImagePicker>((ref) {
  final picker = ImagePicker();
  return () async {
    final file = await picker.pickImage(source: ImageSource.gallery);
    return file?.path;
  };
});

class CaptureException implements Exception {
  final String message;

  const CaptureException(this.message);

  @override
  String toString() => message;
}

class CaptureState {
  final CaptureMode activeMode;
  final bool isFlashOn;
  final bool isFrontCamera;
  final bool isCapturing;
  final String? capturedImagePath;
  final CameraController? controller;
  final bool isCameraInitialized;
  final String? cameraError;
  final ImageQualityReport? qualityWarning;

  const CaptureState({
    this.activeMode = CaptureMode.single,
    this.isFlashOn = false,
    this.isFrontCamera = false,
    this.isCapturing = false,
    this.capturedImagePath,
    this.controller,
    this.isCameraInitialized = false,
    this.cameraError,
    this.qualityWarning,
  });

  CaptureState copyWith({
    CaptureMode? activeMode,
    bool? isFlashOn,
    bool? isFrontCamera,
    bool? isCapturing,
    String? capturedImagePath,
    CameraController? controller,
    bool? isCameraInitialized,
    String? cameraError,
    ImageQualityReport? qualityWarning,
    bool clearCapturedImagePath = false,
    bool clearController = false,
    bool clearCameraError = false,
    bool clearQualityWarning = false,
  }) {
    return CaptureState(
      activeMode: activeMode ?? this.activeMode,
      isFlashOn: isFlashOn ?? this.isFlashOn,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      isCapturing: isCapturing ?? this.isCapturing,
      capturedImagePath: clearCapturedImagePath
          ? null
          : capturedImagePath ?? this.capturedImagePath,
      controller: clearController ? null : controller ?? this.controller,
      isCameraInitialized: isCameraInitialized ?? this.isCameraInitialized,
      cameraError: clearCameraError ? null : cameraError ?? this.cameraError,
      qualityWarning: clearQualityWarning
          ? null
          : qualityWarning ?? this.qualityWarning,
    );
  }
}

class CaptureNotifier extends Notifier<CaptureState>
    with WidgetsBindingObserver {
  int _cameraRequestId = 0;
  bool _disposed = false;
  bool _isPaused = false;
  CameraController? _activeController;

  @override
  CaptureState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _disposed = true;
      _cameraRequestId++;
      final controller = _activeController;
      _activeController = null;
      if (controller != null) unawaited(controller.dispose());
    });
    unawaited(_initCamera());
    return const CaptureState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        unawaited(pauseCamera());
      case AppLifecycleState.resumed:
        unawaited(resumeCamera());
    }
  }

  /// Releases the active camera controller when the app moves to the background.
  Future<void> pauseCamera() async {
    if (_disposed || _isPaused) return;
    _isPaused = true;
    _cameraRequestId++;
    final controller = _activeController;
    _activeController = null;
    state = state.copyWith(
      isCameraInitialized: false,
      isFlashOn: false,
      clearController: true,
    );
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (_) {
        // Ignore disposal errors when backgrounding.
      }
    }
  }

  /// Re-initializes the camera when the app returns to the foreground.
  Future<void> resumeCamera() async {
    if (_disposed) return;
    if (!_isPaused &&
        (_activeController != null || state.isCameraInitialized)) {
      return;
    }
    _isPaused = false;
    await _initCamera();
  }

  Future<void> _initCamera() async {
    final requestId = ++_cameraRequestId;
    try {
      final cameras = await availableCameras();
      if (_disposed || requestId != _cameraRequestId) return;
      if (cameras.isEmpty) {
        throw const CaptureException('No camera is available.');
      }

      final camera = state.isFrontCamera
          ? cameras.firstWhere(
              (c) => c.lensDirection == CameraLensDirection.front,
              orElse: () => cameras.first,
            )
          : cameras.firstWhere(
              (c) => c.lensDirection == CameraLensDirection.back,
              orElse: () => cameras.first,
            );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (_disposed || requestId != _cameraRequestId) {
        await controller.dispose();
        return;
      }
      _activeController = controller;
      state = state.copyWith(
        controller: controller,
        isCameraInitialized: true,
        clearCameraError: true,
      );
    } catch (_) {
      if (!_disposed && requestId == _cameraRequestId) {
        state = state.copyWith(
          isCameraInitialized: false,
          cameraError:
              'Camera unavailable. Check camera permission and try again.',
          clearController: true,
        );
      }
    }
  }

  void setMode(CaptureMode mode) {
    state = state.copyWith(activeMode: mode);
  }

  Future<void> toggleFlash() async {
    final controller = state.controller;
    if (controller == null || !state.isCameraInitialized) {
      throw const CaptureException('Camera is not ready.');
    }

    final nextFlash = !state.isFlashOn;
    try {
      await controller.setFlashMode(
        nextFlash ? FlashMode.torch : FlashMode.off,
      );
    } on CameraException {
      throw const CaptureException('Flash is unavailable on this camera.');
    }

    if (!_disposed && identical(state.controller, controller)) {
      state = state.copyWith(isFlashOn: nextFlash);
    }
  }

  Future<void> switchCamera() async {
    final nextFront = !state.isFrontCamera;
    final previousController = _activeController;
    _activeController = null;
    _cameraRequestId++;
    state = state.copyWith(
      isFrontCamera: nextFront,
      isCameraInitialized: false,
      clearController: true,
      clearCameraError: true,
    );
    try {
      await previousController?.dispose();
    } catch (_) {
      if (!_disposed) {
        state = state.copyWith(
          cameraError: 'Unable to switch cameras. Please try again.',
        );
      }
      return;
    }
    await _initCamera();
  }

  /// Picks an image from the device gallery and processes it like a capture.
  /// Returns `null` when the user cancels selection.
  Future<String?> pickFromGallery() async {
    if (state.isCapturing) {
      throw const CaptureException('A capture is already in progress.');
    }

    final String? pickedPath;
    try {
      pickedPath = await ref.read(galleryImagePickerProvider)();
    } on PlatformException {
      throw const CaptureException('Unable to open gallery. Please try again.');
    } on Exception {
      throw const CaptureException('Unable to open gallery. Please try again.');
    }

    if (pickedPath == null || pickedPath.isEmpty || _disposed) {
      return null;
    }
    return takePicture(pickedPath);
  }

  void clearQualityWarning() {
    if (!_disposed && state.qualityWarning != null) {
      state = state.copyWith(clearQualityWarning: true);
    }
  }

  Future<String> takePicture([String? rawPath]) async {
    if (state.isCapturing) {
      throw const CaptureException('A capture is already in progress.');
    }
    state = state.copyWith(
      isCapturing: true,
      clearCapturedImagePath: true,
      clearCameraError: true,
      clearQualityWarning: true,
    );

    try {
      late final ProcessedCaptureResult processed;
      if (rawPath != null && rawPath.isNotEmpty) {
        processed = await ImageProcessor.processWithQuality(rawPath);
      } else if (state.controller != null && state.isCameraInitialized) {
        final xFile = await state.controller!.takePicture();
        processed = await ImageProcessor.processWithQuality(xFile.path);
        // Clean up the raw temp file created by the camera plugin.
        try {
          await File(xFile.path).delete();
        } catch (_) {
          // Best-effort cleanup of raw temp capture.
        }
      } else {
        throw const CaptureException('Camera is not ready.');
      }

      final finalPath = processed.file.path;
      final qualityWarning = processed.quality.isAcceptable
          ? null
          : processed.quality;
      if (!_disposed) {
        state = state.copyWith(
          capturedImagePath: finalPath,
          qualityWarning: qualityWarning,
          clearQualityWarning: qualityWarning == null,
        );
      }
      return finalPath;
    } on CaptureException {
      rethrow;
    } on Exception {
      throw const CaptureException('Unable to capture or process the photo.');
    } on Error {
      throw const CaptureException('Unable to capture or process the photo.');
    } finally {
      if (!_disposed) state = state.copyWith(isCapturing: false);
    }
  }
}

final captureProvider = NotifierProvider<CaptureNotifier, CaptureState>(
  CaptureNotifier.new,
);
