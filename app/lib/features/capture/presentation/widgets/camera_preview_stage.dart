import 'package:material_ui/material_ui.dart';

import 'capture_colors.dart';
import 'viewfinder_overlay.dart';

/// Full-bleed camera preview shell with centered corner-bracket reticle.
///
/// Replace the [ColoredBox] with a live camera preview widget later without
/// changing surrounding layout.
class CameraPreviewStage extends StatelessWidget {
  final List<Widget> overlays;

  const CameraPreviewStage({super.key, this.overlays = const []});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: CaptureColors.cameraBackground),
        const ViewfinderOverlay(),
        ...overlays,
      ],
    );
  }
}
