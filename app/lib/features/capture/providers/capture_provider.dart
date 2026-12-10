import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/capture_mode.dart';
import '../domain/image_processor.dart';

class CaptureState {
  final CaptureMode activeMode;
  final bool isFlashOn;
  final bool isFrontCamera;
  final bool isCapturing;
  final String? capturedImagePath;

  const CaptureState({
    this.activeMode = CaptureMode.single,
    this.isFlashOn = false,
    this.isFrontCamera = false,
    this.isCapturing = false,
    this.capturedImagePath,
  });

  CaptureState copyWith({
    CaptureMode? activeMode,
    bool? isFlashOn,
    bool? isFrontCamera,
    bool? isCapturing,
    String? capturedImagePath,
  }) {
    return CaptureState(
      activeMode: activeMode ?? this.activeMode,
      isFlashOn: isFlashOn ?? this.isFlashOn,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      isCapturing: isCapturing ?? this.isCapturing,
      capturedImagePath: capturedImagePath ?? this.capturedImagePath,
    );
  }
}

class CaptureNotifier extends Notifier<CaptureState> {
  @override
  CaptureState build() => const CaptureState();

  void setMode(CaptureMode mode) {
    state = state.copyWith(activeMode: mode);
  }

  void toggleFlash() {
    state = state.copyWith(isFlashOn: !state.isFlashOn);
  }

  void switchCamera() {
    state = state.copyWith(isFrontCamera: !state.isFrontCamera);
  }

  Future<String> takePicture([String? rawPath]) async {
    state = state.copyWith(isCapturing: true);

    String finalPath;
    if (rawPath != null && rawPath.isNotEmpty) {
      final processedFile = await ImageProcessor.process(rawPath);
      finalPath = processedFile.path;
    } else {
      await Future.delayed(const Duration(milliseconds: 300));
      finalPath = '/tmp/captured_photo.jpg';
    }

    state = state.copyWith(isCapturing: false, capturedImagePath: finalPath);
    return finalPath;
  }
}

final captureProvider = NotifierProvider<CaptureNotifier, CaptureState>(
  CaptureNotifier.new,
);
