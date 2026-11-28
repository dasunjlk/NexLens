import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class CaptureActionBar extends StatelessWidget {
  final VoidCallback onGalleryTap;
  final VoidCallback onShutterTap;
  final VoidCallback onSwitchCameraTap;
  final bool isCapturing;
  final Axis direction;

  const CaptureActionBar({
    super.key,
    required this.onGalleryTap,
    required this.onShutterTap,
    required this.onSwitchCameraTap,
    this.isCapturing = false,
    this.direction = Axis.horizontal,
  });

  @override
  Widget build(BuildContext context) {
    final children = [
      IconButton(
        onPressed: onGalleryTap,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.secondary.withValues(alpha: 0.8),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.all(AppSpacing.md),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.medium),
          ),
        ),
        icon: const Icon(Icons.photo_library_outlined, size: 26),
      ),
      GestureDetector(
        key: const Key('capture-shutter'),
        onTap: isCapturing ? null : onShutterTap,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: isCapturing
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.black87,
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
      IconButton(
        onPressed: onSwitchCameraTap,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.secondary.withValues(alpha: 0.8),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.all(AppSpacing.md),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.medium),
          ),
        ),
        icon: const Icon(Icons.sync_outlined, size: 26),
      ),
    ];

    if (direction == Axis.vertical) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: children,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: children,
      ),
    );
  }
}
