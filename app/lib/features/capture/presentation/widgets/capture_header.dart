export 'camera_top_bar.dart';

import 'package:flutter/material.dart';

import 'camera_top_bar.dart';

/// Back-compat wrapper around [CameraTopBar].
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
    return CameraTopBar(isFlashOn: isFlashOn, onFlashToggle: onFlashToggle);
  }
}
