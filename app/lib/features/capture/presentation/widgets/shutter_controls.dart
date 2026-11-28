import 'package:flutter/material.dart';

import 'capture_colors.dart';

/// Gallery / shutter / flip controls that scale from available space.
class ShutterControls extends StatelessWidget {
  final VoidCallback onGalleryTap;
  final VoidCallback onShutterTap;
  final VoidCallback onSwitchCameraTap;
  final bool isCapturing;
  final Axis direction;
  final bool compact;
  final bool large;

  const ShutterControls({
    super.key,
    required this.onGalleryTap,
    required this.onShutterTap,
    required this.onSwitchCameraTap,
    this.isCapturing = false,
    this.direction = Axis.horizontal,
    this.compact = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sizes = _resolveSizes(constraints);
        final gap = sizes.gap;

        final children = <Widget>[
          _SecondaryButton(
            icon: Icons.photo_library_outlined,
            size: sizes.secondary,
            onTap: onGalleryTap,
          ),
          _ShutterButton(
            size: sizes.shutter,
            isCapturing: isCapturing,
            onTap: onShutterTap,
          ),
          _SecondaryButton(
            icon: Icons.cameraswitch_outlined,
            size: sizes.secondary,
            onTap: onSwitchCameraTap,
          ),
        ];

        if (direction == Axis.vertical) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                children[0],
                SizedBox(height: gap),
                children[1],
                SizedBox(height: gap),
                children[2],
              ],
            ),
          );
        }

        return FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              children[0],
              SizedBox(width: gap),
              children[1],
              SizedBox(width: gap),
              children[2],
            ],
          ),
        );
      },
    );
  }

  _ControlSizes _resolveSizes(BoxConstraints constraints) {
    final maxSpan = direction == Axis.vertical
        ? constraints.maxHeight
        : constraints.maxWidth;

    double shutter;
    double secondary;
    if (compact) {
      shutter = 64;
      secondary = 44;
    } else if (large) {
      shutter = 84;
      secondary = 56;
    } else {
      shutter = 72;
      secondary = 48;
    }

    final minNeeded = shutter + secondary * 2 + 24;
    if (maxSpan.isFinite && maxSpan > 0 && maxSpan < minNeeded) {
      final scale = (maxSpan / minNeeded).clamp(0.55, 1.0);
      shutter *= scale;
      secondary *= scale;
    }

    return _ControlSizes(
      shutter: shutter.clamp(40.0, 84.0),
      secondary: secondary.clamp(32.0, 56.0),
      gap: compact ? 8.0 : 12.0,
    );
  }
}

class _ControlSizes {
  final double shutter;
  final double secondary;
  final double gap;

  const _ControlSizes({
    required this.shutter,
    required this.secondary,
    required this.gap,
  });
}

class _SecondaryButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback onTap;

  const _SecondaryButton({
    required this.icon,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CaptureColors.surfaceElevated,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: CaptureColors.onSurface, size: size * 0.45),
        ),
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  final double size;
  final bool isCapturing;
  final VoidCallback onTap;

  const _ShutterButton({
    required this.size,
    required this.isCapturing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Shutter',
      child: GestureDetector(
        key: const Key('capture-shutter'),
        onTap: isCapturing ? null : onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: CaptureColors.onSurface, width: 3.5),
          ),
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: CaptureColors.onSurface,
              shape: BoxShape.circle,
            ),
            child: isCapturing
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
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
    );
  }
}

/// Back-compat alias.
typedef CaptureActionBar = ShutterControls;
