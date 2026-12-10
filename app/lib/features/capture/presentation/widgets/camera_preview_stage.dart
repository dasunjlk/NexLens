import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import 'capture_colors.dart';
import 'viewfinder_overlay.dart';

/// Full-bleed camera preview shell with centered corner-bracket reticle.
/// Renders live camera feed when [cameraController] is initialized and ready.
class CameraPreviewStage extends StatelessWidget {
  final CameraController? cameraController;
  final List<Widget> overlays;

  const CameraPreviewStage({
    super.key,
    this.cameraController,
    this.overlays = const [],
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
      children: [background, const ViewfinderOverlay(), ...overlays],
    );
  }
}
