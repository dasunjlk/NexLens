import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../providers/capture_provider.dart';
import 'widgets/app_navigation.dart';
import 'widgets/camera_preview_stage.dart';
import 'widgets/camera_top_bar.dart';
import 'widgets/capture_colors.dart';
import 'widgets/capture_panel_metrics.dart';
import 'widgets/mode_selector.dart';
import 'widgets/shutter_controls.dart';

class CaptureScreen extends ConsumerWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captureState = ref.watch(captureProvider);
    final captureNotifier = ref.read(captureProvider.notifier);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        backgroundColor: CaptureColors.cameraBackground,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final windowSize = MediaQuery.sizeOf(context);
            final availableSize = Size(
              constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : windowSize.width,
              constraints.maxHeight.isFinite
                  ? constraints.maxHeight
                  : windowSize.height,
            );

            return OrientationBuilder(
              builder: (context, orientation) {
                final layout = resolveCaptureLayout(orientation);
                final large =
                    availableSize.shortestSide >= AppBreakpoints.compactMax;

                return switch (layout) {
                  CaptureLayoutKind.portrait => _PortraitLayout(
                    state: captureState,
                    notifier: captureNotifier,
                    large: large,
                  ),
                  CaptureLayoutKind.landscape => _LandscapeLayout(
                    state: captureState,
                    notifier: captureNotifier,
                    large: large,
                  ),
                };
              },
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Portrait — phone and tablet
// ---------------------------------------------------------------------------

class _PortraitLayout extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;
  final bool large;

  const _PortraitLayout({
    required this.state,
    required this.notifier,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SafeArea(
            top: true,
            bottom: false,
            left: false,
            right: false,
            child: CameraPreviewStage(
              cameraController: state.controller,
              cameraError: state.cameraError,
              overlays: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: CameraTopBar(
                      isFlashOn: state.isFlashOn,
                      onFlashToggle: () => _toggleFlash(context, notifier),
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: _BottomControlCluster(
                      state: state,
                      notifier: notifier,
                      large: large,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        CaptureBottomNav(selectedIndex: 0, onTabSelected: (_) {}),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Landscape — phone and tablet
// Rail | Preview | Control column (gallery, shutter, flip)
// ---------------------------------------------------------------------------

class _LandscapeLayout extends StatelessWidget {
  final CaptureState state;
  final CaptureNotifier notifier;
  final bool large;

  const _LandscapeLayout({
    required this.state,
    required this.notifier,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final sidePanelWidth = large
        ? CapturePanelMetrics.tabletSidePanelWidth
        : CapturePanelMetrics.phoneSidePanelWidth;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppNavigation.rail(
          selectedIndex: 0,
          onTabSelected: (_) {},
          compact: true,
          railMinWidth: sidePanelWidth,
        ),
        Expanded(
          child: SafeArea(
            top: true,
            bottom: false,
            left: false,
            right: false,
            child: CameraPreviewStage(
              cameraController: state.controller,
              cameraError: state.cameraError,
              overlays: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    left: false,
                    right: false,
                    child: CameraTopBar(
                      isFlashOn: state.isFlashOn,
                      onFlashToggle: () => _toggleFlash(context, notifier),
                      verticalPadding: CapturePanelMetrics.panelVerticalPadding,
                      flashSize: CapturePanelMetrics.landscapeFlashButtonSize,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SafeArea(
                    top: false,
                    left: false,
                    right: false,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.md,
                        right: AppSpacing.md,
                        bottom: 12,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: ModeSelector(
                          activeMode: state.activeMode,
                          onModeSelected: notifier.setMode,
                          compact: !large,
                          large: large,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _SideControlColumn(
          contentWidth: sidePanelWidth,
          rightInset: insets.right,
          topInset: insets.top,
          bottomInset: insets.bottom,
          state: state,
          notifier: notifier,
          compact: !large,
          large: large,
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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: ModeSelector(
                  activeMode: state.activeMode,
                  onModeSelected: notifier.setMode,
                  large: large,
                ),
              ),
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
        ),
      ),
    );
  }
}

/// Dedicated camera-control column — never mixed with navigation.
class _SideControlColumn extends StatelessWidget {
  final double contentWidth;
  final double rightInset;
  final double topInset;
  final double bottomInset;
  final CaptureState state;
  final CaptureNotifier notifier;
  final bool compact;
  final bool large;

  const _SideControlColumn({
    required this.contentWidth,
    required this.rightInset,
    required this.topInset,
    required this.bottomInset,
    required this.state,
    required this.notifier,
    required this.compact,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('landscape-right-control-panel'),
      width: contentWidth + rightInset,
      child: ColoredBox(
        color: Colors.transparent, // Completely transparent floating background
        child: Padding(
          padding: EdgeInsets.only(
            top: topInset,
            bottom: bottomInset,
            right: rightInset,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: CapturePanelMetrics.panelVerticalPadding,
            ),
            child: SizedBox(
              width: contentWidth,
              child: ShutterControls(
                direction: Axis.vertical,
                compact: compact,
                large: large,
                isCapturing: state.isCapturing,
                onGalleryTap: () => _showGallerySnack(context),
                onShutterTap: () => _capturePhoto(context, notifier),
                onSwitchCameraTap: notifier.switchCamera,
              ),
            ),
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

Future<void> _toggleFlash(
  BuildContext context,
  CaptureNotifier notifier,
) async {
  try {
    await notifier.toggleFlash();
  } on CaptureException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

Future<void> _capturePhoto(
  BuildContext context,
  CaptureNotifier notifier,
) async {
  try {
    final path = await notifier.takePicture();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Photo captured: $path')));
    }
  } on CaptureException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}
