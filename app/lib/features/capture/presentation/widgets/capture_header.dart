import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class CaptureHeader extends StatelessWidget {
  final VoidCallback onFlashToggle;
  final bool isFlashOn;

  const CaptureHeader({
    super.key,
    required this.onFlashToggle,
    this.isFlashOn = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'NexLens',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            IconButton(
              onPressed: onFlashToggle,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.secondary.withValues(alpha: 0.8),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.medium),
                ),
              ),
              icon: Icon(
                isFlashOn ? Icons.flash_on : Icons.flash_off,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
