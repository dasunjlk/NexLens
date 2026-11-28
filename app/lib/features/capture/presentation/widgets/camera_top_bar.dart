import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import 'capture_colors.dart';
import 'flash_button.dart';

/// Transparent overlay top bar: title left, optional flash right.
class CameraTopBar extends StatelessWidget {
  final bool isFlashOn;
  final VoidCallback? onFlashToggle;
  final bool showFlash;

  const CameraTopBar({
    super.key,
    this.isFlashOn = false,
    this.onFlashToggle,
    this.showFlash = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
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
            FlashButton(isFlashOn: isFlashOn, onToggle: onFlashToggle!),
        ],
      ),
    );
  }
}
