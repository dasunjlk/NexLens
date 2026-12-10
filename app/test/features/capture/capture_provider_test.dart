import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/capture/providers/capture_provider.dart';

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
}

class _NoCameraPlatform extends CameraPlatform {
  @override
  Future<List<CameraDescription>> availableCameras() async => [];
}
