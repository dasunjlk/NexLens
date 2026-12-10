import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import 'capture_colors.dart';
import 'viewfinder_overlay.dart';

/// Full-bleed camera preview shell with centered corner-bracket reticle.
/// Renders live camera feed when [cameraController] is initialized and ready.
class CameraPreviewStage extends StatelessWidget {
  final CameraController? cameraController;
  final List<Widget> overlays;
  final String? cameraError;

  const CameraPreviewStage({
    super.key,
    this.cameraController,
    this.overlays = const [],
    this.cameraError,
  });

  @override
  Widget build(BuildContext context) {
    Widget background;
    if (cameraController != null && cameraController!.value.isInitialized) {
      background = CameraPreview(cameraController!);
    } else {
      background = const ColoredBox(color: CaptureColors.cameraBackground);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        background,
        if (cameraError == null) const ViewfinderOverlay(),
        if (cameraError != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                cameraError!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: Colors.white),
              ),
            ),
          ),
        ...overlays,
      ],
    );
  }
}
