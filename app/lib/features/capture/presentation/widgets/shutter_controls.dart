import 'package:material_ui/material_ui.dart';

import 'capture_colors.dart';
import 'capture_panel_metrics.dart';

/// Gallery / shutter / flip controls that scale from available space.
class ShutterControls extends StatelessWidget {
  final VoidCallback? onGalleryTap;
  final VoidCallback onShutterTap;
  final VoidCallback onSwitchCameraTap;
  final bool isCapturing;
  final Axis direction;
  final bool compact;
  final bool large;

  const ShutterControls({
    super.key,
    this.onGalleryTap,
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
            buttonKey: const Key('gallery-control'),
            icon: Icons.photo_library_outlined,
            size: sizes.secondary,
            onTap: isCapturing ? null : onGalleryTap,
            disabledTooltip: 'Gallery import unavailable in this build',
          ),
          _ShutterButton(
            size: sizes.shutter,
            isCapturing: isCapturing,
            onTap: isCapturing ? null : onShutterTap,
          ),
          _SecondaryButton(
            buttonKey: const Key('flip-control'),
            icon: Icons.cameraswitch_outlined,
            size: sizes.secondary,
            onTap: isCapturing ? null : onSwitchCameraTap,
          ),
        ];

        if (direction == Axis.vertical) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                flex: sizes.secondary.ceil(),
                fit: FlexFit.loose,
                child: children[0],
              ),
              Flexible(
                flex: sizes.shutter.ceil(),
                fit: FlexFit.loose,
                child: children[1],
              ),
              Flexible(
                flex: sizes.secondary.ceil(),
                fit: FlexFit.loose,
                child: children[2],
              ),
            ],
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
      shutter = 80;
      secondary = 52;
    } else {
      shutter = 72;
      secondary = 48;
    }

    if (compact) {
      shutter = CapturePanelMetrics.phoneShutterSize;
      secondary = CapturePanelMetrics.phoneSecondaryButtonSize;
    }

    final controlHeight = shutter + secondary * 2;
    final minimumSpacing = direction == Axis.vertical ? 64.0 : 24.0;
    final minNeeded = controlHeight + minimumSpacing;
    if (maxSpan.isFinite && maxSpan > 0 && maxSpan < minNeeded) {
      final scale = direction == Axis.vertical
          ? ((maxSpan - minimumSpacing).clamp(0.0, controlHeight) /
                    controlHeight)
                .clamp(0.0, 1.0)
          : (maxSpan / minNeeded).clamp(0.55, 1.0);
      shutter *= scale;
      secondary *= scale;
    }

    return _ControlSizes(
      shutter: shutter.clamp(direction == Axis.vertical ? 0.0 : 40.0, 80.0),
      secondary: secondary.clamp(direction == Axis.vertical ? 0.0 : 32.0, 52.0),
      gap: compact ? 16.0 : 12.0,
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
  final Key? buttonKey;
  final IconData icon;
  final double size;
  final VoidCallback? onTap;
  final String? disabledTooltip;

  const _SecondaryButton({
    this.buttonKey,
    required this.icon,
    required this.size,
    required this.onTap,
    this.disabledTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final button = Material(
      key: buttonKey,
      color: CaptureColors.surfaceElevated,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            color: enabled
                ? CaptureColors.onSurface
                : CaptureColors.onSurface.withValues(alpha: 0.38),
            size: size * 0.45,
          ),
        ),
      ),
    );

    if (enabled || disabledTooltip == null) {
      return button;
    }
    return Semantics(
      button: true,
      enabled: false,
      label: disabledTooltip,
      child: Tooltip(message: disabledTooltip!, child: button),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  final double size;
  final bool isCapturing;
  final VoidCallback? onTap;

  const _ShutterButton({
    required this.size,
    required this.isCapturing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = !isCapturing && onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Shutter',
      child: GestureDetector(
        key: const Key('capture-shutter'),
        onTap: enabled ? onTap : null,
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
