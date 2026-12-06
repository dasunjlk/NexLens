import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import 'capture_colors.dart';
import 'capture_panel_metrics.dart';
import 'flash_button.dart';

/// Transparent overlay top bar: title left, optional flash right.
class CameraTopBar extends StatelessWidget {
  final bool isFlashOn;
  final VoidCallback? onFlashToggle;
  final bool showFlash;
  final double verticalPadding;
  final double flashSize;

  const CameraTopBar({
    super.key,
    this.isFlashOn = false,
    this.onFlashToggle,
    this.showFlash = true,
    this.verticalPadding = AppSpacing.sm,
    this.flashSize = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: CapturePanelMetrics.panelHorizontalPadding,
        vertical: verticalPadding,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'NexLens',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: CaptureColors.onSurface,
                shadows: const [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 8,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showFlash && onFlashToggle != null)
            FlashButton(
              isFlashOn: isFlashOn,
              onToggle: onFlashToggle!,
              size: flashSize,
            ),
        ],
      ),
    );
  }
}
