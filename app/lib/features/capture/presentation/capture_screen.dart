import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../providers/capture_provider.dart';
import 'widgets/app_navigation.dart';
import 'widgets/camera_preview_stage.dart';
import 'widgets/camera_top_bar.dart';
import 'widgets/capture_colors.dart';
import 'widgets/flash_button.dart';
import 'widgets/mode_selector.dart';
import 'widgets/shutter_controls.dart';

class CaptureScreen extends ConsumerWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captureState = ref.watch(captureProvider);
    final captureNotifier = ref.read(captureProvider.notifier);

    return Scaffold(
      backgroundColor: CaptureColors.scaffold,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final layout = resolveCaptureLayout(size);

          return SafeArea(
            child: switch (layout) {
              CaptureLayoutKind.phonePortrait => _PhonePortraitLayout(
                state: captureState,
                notifier: captureNotifier,
              ),
              CaptureLayoutKind.phoneLandscape => _PhoneLandscapeLayout(
                state: captureState,
                notifier: captureNotifier,
              ),
              CaptureLayoutKind.tabletPortrait => _TabletPortraitLayout(
                state: captureState,
                notifier: captureNotifier,
              ),
              CaptureLayoutKind.tabletLandscape => _TabletLandscapeLayout(
                state: captureState,
                notifier: captureNotifier,
              ),
            },
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Phone portrait — compact width, portrait
// ---------------------------------------------------------------------------

class _PhonePortraitLayout extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;

  const _PhonePortraitLayout({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: CameraPreviewStage(
            overlays: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CameraTopBar(
                  isFlashOn: state.isFlashOn,
                  onFlashToggle: notifier.toggleFlash,
                ),
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.md,
                child: _BottomControlCluster(
                  state: state,
                  notifier: notifier,
                  large: false,
                ),
              ),
            ],
          ),
        ),
        AppNavigation.bottom(selectedIndex: 0, onTabSelected: (_) {}),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Phone landscape — compact/medium width, landscape
// Rail | Preview | Control column (flash, modes, shutter)
// ---------------------------------------------------------------------------

class _PhoneLandscapeLayout extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;

  const _PhoneLandscapeLayout({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppNavigation.rail(
          selectedIndex: 0,
          onTabSelected: (_) {},
          compact: true,
          railMinWidth: 56,
        ),
        Expanded(
          child: CameraPreviewStage(
            overlays: [
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.md,
                child: Text(
                  'NexLens',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: CaptureColors.onSurface,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _SideControlColumn(
          width: 112,
          state: state,
          notifier: notifier,
          compact: true,
          showFlash: true,
          modeDirection: Axis.vertical,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tablet portrait — medium/expanded width, portrait
// ---------------------------------------------------------------------------

class _TabletPortraitLayout extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;

  const _TabletPortraitLayout({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppNavigation.rail(
          selectedIndex: 0,
          onTabSelected: (_) {},
          railMinWidth: 80,
        ),
        Expanded(
          child: CameraPreviewStage(
            overlays: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CameraTopBar(
                  isFlashOn: state.isFlashOn,
                  onFlashToggle: notifier.toggleFlash,
                ),
              ),
              Positioned(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.lg,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _BottomControlCluster(
                      state: state,
                      notifier: notifier,
                      large: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tablet landscape — expanded width, landscape
// Rail | Preview + overlay top bar | Control panel (modes + shutter only)
// ---------------------------------------------------------------------------

class _TabletLandscapeLayout extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;

  const _TabletLandscapeLayout({required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppNavigation.rail(
          selectedIndex: 0,
          onTabSelected: (_) {},
          railMinWidth: 80,
        ),
        Expanded(
          child: CameraPreviewStage(
            overlays: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CameraTopBar(
                  isFlashOn: state.isFlashOn,
                  onFlashToggle: notifier.toggleFlash,
                ),
              ),
            ],
          ),
        ),
        _SideControlColumn(
          width: 160,
          state: state,
          notifier: notifier,
          compact: false,
          large: true,
          showFlash: false,
          modeDirection: Axis.vertical,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared clusters
// ---------------------------------------------------------------------------

class _BottomControlCluster extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;
  final bool large;

  const _BottomControlCluster({
    required this.state,
    required this.notifier,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ModeSelector(
          activeMode: state.activeMode,
          onModeSelected: notifier.setMode,
          large: large,
        ),
        SizedBox(height: large ? AppSpacing.lg : AppSpacing.md),
        ShutterControls(
          large: large,
          isCapturing: state.isCapturing,
          onGalleryTap: () => _showGallerySnack(context),
          onShutterTap: () => _capturePhoto(context, notifier),
          onSwitchCameraTap: notifier.switchCamera,
        ),
      ],
    );
  }
}

/// Dedicated camera-control column — never mixed with navigation.
class _SideControlColumn extends StatelessWidget {
  final double width;
  final CaptureState state;
  final CaptureNotifier notifier;
  final bool compact;
  final bool large;
  final bool showFlash;
  final Axis modeDirection;

  const _SideControlColumn({
    required this.width,
    required this.state,
    required this.notifier,
    required this.compact,
    required this.showFlash,
    required this.modeDirection,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: ColoredBox(
        color: CaptureColors.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: [
              if (showFlash) ...[
                FlashButton(
                  isFlashOn: state.isFlashOn,
                  onToggle: notifier.toggleFlash,
                  size: compact ? 40 : 44,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ModeSelector(
                    activeMode: state.activeMode,
                    onModeSelected: notifier.setMode,
                    direction: modeDirection,
                    large: large,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Center(
                  child: ShutterControls(
                    direction: Axis.vertical,
                    compact: compact,
                    large: large && !compact,
                    isCapturing: state.isCapturing,
                    onGalleryTap: () => _showGallerySnack(context),
                    onShutterTap: () => _capturePhoto(context, notifier),
                    onSwitchCameraTap: notifier.switchCamera,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showGallerySnack(BuildContext context) {
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Gallery picker opened')));
}

Future<void> _capturePhoto(
  BuildContext context,
  CaptureNotifier notifier,
) async {
  final path = await notifier.takePicture();
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Photo captured: $path')));
  }
}
