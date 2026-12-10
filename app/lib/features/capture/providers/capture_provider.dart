import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/capture_mode.dart';
import '../domain/image_processor.dart';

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

  const CaptureState({
    this.activeMode = CaptureMode.single,
    this.isFlashOn = false,
    this.isFrontCamera = false,
    this.isCapturing = false,
    this.capturedImagePath,
    this.controller,
    this.isCameraInitialized = false,
    this.cameraError,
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
    bool clearCapturedImagePath = false,
    bool clearController = false,
    bool clearCameraError = false,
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
    );
  }
}

class CaptureNotifier extends Notifier<CaptureState> {
  int _cameraRequestId = 0;
  bool _disposed = false;
  CameraController? _activeController;

  @override
  CaptureState build() {
    ref.onDispose(() {
      _disposed = true;
      _cameraRequestId++;
      final controller = _activeController;
      _activeController = null;
      if (controller != null) unawaited(controller.dispose());
    });
    unawaited(_initCamera());
    return const CaptureState();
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

  Future<String> takePicture([String? rawPath]) async {
    if (state.isCapturing) {
      throw const CaptureException('A capture is already in progress.');
    }
    state = state.copyWith(
      isCapturing: true,
      clearCapturedImagePath: true,
      clearCameraError: true,
    );

    try {
      late final String finalPath;
      if (rawPath != null && rawPath.isNotEmpty) {
        final processedFile = await ImageProcessor.process(rawPath);
        finalPath = processedFile.path;
      } else if (state.controller != null && state.isCameraInitialized) {
        final xFile = await state.controller!.takePicture();
        final processedFile = await ImageProcessor.process(xFile.path);
        finalPath = processedFile.path;
      } else {
        throw const CaptureException('Camera is not ready.');
      }

      if (!_disposed) {
        state = state.copyWith(capturedImagePath: finalPath);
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
