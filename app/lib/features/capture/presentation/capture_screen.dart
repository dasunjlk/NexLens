import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../providers/capture_provider.dart';
import 'widgets/capture_action_bar.dart';
import 'widgets/capture_bottom_nav.dart';
import 'widgets/capture_header.dart';
import 'widgets/capture_mode_pills.dart';
import 'widgets/viewfinder_overlay.dart';

class CaptureScreen extends ConsumerWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captureState = ref.watch(captureProvider);
    final captureNotifier = ref.read(captureProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.black,
      body: ResponsiveLayout(
        mobile: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.landscape) {
              return _PhoneLandscapeCapture(
                captureState: captureState,
                captureNotifier: captureNotifier,
              );
            }
            return _PhonePortraitCapture(
              captureState: captureState,
              captureNotifier: captureNotifier,
            );
          },
        ),
        tablet: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.landscape) {
              return _TabletLandscapeCapture(
                captureState: captureState,
                captureNotifier: captureNotifier,
              );
            }
            return _TabletPortraitCapture(
              captureState: captureState,
              captureNotifier: captureNotifier,
            );
          },
        ),
      ),
    );
  }
}

class _PhonePortraitCapture extends StatelessWidget {
  final CaptureState captureState;
  final CaptureNotifier captureNotifier;

  const _PhonePortraitCapture({
    required this.captureState,
    required this.captureNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CaptureHeader(
          onFlashToggle: captureNotifier.toggleFlash,
          isFlashOn: captureState.isFlashOn,
        ),
        Expanded(
          child: _PreviewStage(
            captureState: captureState,
            captureNotifier: captureNotifier,
            bracketAlignmentY: -0.15,
            overlayControlsAtBottom: true,
          ),
        ),
        CaptureBottomNav(selectedIndex: 0, onTabSelected: (_) {}),
      ],
    );
  }
}

class _PhoneLandscapeCapture extends StatelessWidget {
  final CaptureState captureState;
  final CaptureNotifier captureNotifier;

  const _PhoneLandscapeCapture({
    required this.captureState,
    required this.captureNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _PreviewStage(
                  captureState: captureState,
                  captureNotifier: captureNotifier,
                  bracketAlignmentY: 0,
                  overlayControlsAtBottom: false,
                  showModePills: true,
                ),
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  child: _CompactLandscapeHeader(
                    isFlashOn: captureState.isFlashOn,
                    onFlashToggle: captureNotifier.toggleFlash,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 112,
            child: ColoredBox(
              color: Colors.black,
              child: Column(
                children: [
                  Expanded(
                    child: CaptureActionBar(
                      direction: Axis.vertical,
                      isCapturing: captureState.isCapturing,
                      onGalleryTap: () => _showGallerySnack(context),
                      onShutterTap: () =>
                          _capturePhoto(context, captureNotifier),
                      onSwitchCameraTap: captureNotifier.switchCamera,
                    ),
                  ),
                  _CompactSideNav(selectedIndex: 0, onTabSelected: (_) {}),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabletPortraitCapture extends StatelessWidget {
  final CaptureState captureState;
  final CaptureNotifier captureNotifier;

  const _TabletPortraitCapture({
    required this.captureState,
    required this.captureNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          const _CaptureNavigationRail(selectedIndex: 0),
          const VerticalDivider(thickness: 1, width: 1, color: Colors.black12),
          Expanded(
            child: Column(
              children: [
                CaptureHeader(
                  onFlashToggle: captureNotifier.toggleFlash,
                  isFlashOn: captureState.isFlashOn,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = math.min(
                        constraints.maxWidth,
                        AppBreakpoints.contentMaxWidth,
                      );
                      return Center(
                        child: SizedBox(
                          width: width,
                          height: constraints.maxHeight,
                          child: _PreviewStage(
                            captureState: captureState,
                            captureNotifier: captureNotifier,
                            bracketAlignmentY: -0.1,
                            overlayControlsAtBottom: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabletLandscapeCapture extends StatelessWidget {
  final CaptureState captureState;
  final CaptureNotifier captureNotifier;

  const _TabletLandscapeCapture({
    required this.captureState,
    required this.captureNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          const _CaptureNavigationRail(selectedIndex: 0),
          const VerticalDivider(thickness: 1, width: 1, color: Colors.black12),
          Expanded(
            child: _PreviewStage(
              captureState: captureState,
              captureNotifier: captureNotifier,
              bracketAlignmentY: 0,
              overlayControlsAtBottom: false,
              showModePills: false,
            ),
          ),
          SizedBox(
            width: 300,
            child: ColoredBox(
              color: Colors.black87,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'NexLens',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          onPressed: captureNotifier.toggleFlash,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.secondary.withValues(
                              alpha: 0.8,
                            ),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadii.medium,
                              ),
                            ),
                          ),
                          icon: Icon(
                            captureState.isFlashOn
                                ? Icons.flash_on
                                : Icons.flash_off,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    CaptureModePills(
                      activeMode: captureState.activeMode,
                      onModeSelected: captureNotifier.setMode,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    CaptureActionBar(
                      direction: Axis.vertical,
                      isCapturing: captureState.isCapturing,
                      onGalleryTap: () => _showGallerySnack(context),
                      onShutterTap: () =>
                          _capturePhoto(context, captureNotifier),
                      onSwitchCameraTap: captureNotifier.switchCamera,
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Camera preview shell + optional overlaid mode pills / action bar.
///
/// The dark [Container] is the placeholder for a future real camera preview;
/// keep this region flexible so aspect ratio is preserved by the parent.
class _PreviewStage extends StatelessWidget {
  final CaptureState captureState;
  final CaptureNotifier captureNotifier;
  final double bracketAlignmentY;
  final bool overlayControlsAtBottom;
  final bool showModePills;

  const _PreviewStage({
    required this.captureState,
    required this.captureNotifier,
    required this.bracketAlignmentY,
    required this.overlayControlsAtBottom,
    this.showModePills = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: Colors.grey.shade900),
        ViewfinderOverlay(alignmentY: bracketAlignmentY),
        if (overlayControlsAtBottom)
          Positioned(
            bottom: AppSpacing.md,
            left: 0,
            right: 0,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showModePills) ...[
                      CaptureModePills(
                        activeMode: captureState.activeMode,
                        onModeSelected: captureNotifier.setMode,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    CaptureActionBar(
                      isCapturing: captureState.isCapturing,
                      onGalleryTap: () => _showGallerySnack(context),
                      onShutterTap: () =>
                          _capturePhoto(context, captureNotifier),
                      onSwitchCameraTap: captureNotifier.switchCamera,
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (showModePills)
          Positioned(
            bottom: AppSpacing.md,
            left: 0,
            right: 0,
            child: Center(
              child: CaptureModePills(
                activeMode: captureState.activeMode,
                onModeSelected: captureNotifier.setMode,
              ),
            ),
          ),
      ],
    );
  }
}

class _CompactLandscapeHeader extends StatelessWidget {
  final bool isFlashOn;
  final VoidCallback onFlashToggle;

  const _CompactLandscapeHeader({
    required this.isFlashOn,
    required this.onFlashToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'NexLens',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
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
          icon: Icon(isFlashOn ? Icons.flash_on : Icons.flash_off, size: 20),
        ),
      ],
    );
  }
}

class _CompactSideNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const _CompactSideNav({
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SideNavIcon(
            icon: Icons.camera_alt,
            selected: selectedIndex == 0,
            onTap: () => onTabSelected(0),
          ),
          _SideNavIcon(
            icon: Icons.history_outlined,
            selected: selectedIndex == 1,
            onTap: () => onTabSelected(1),
          ),
          _SideNavIcon(
            icon: Icons.settings_outlined,
            selected: selectedIndex == 2,
            onTap: () => onTabSelected(2),
          ),
        ],
      ),
    );
  }
}

class _SideNavIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SideNavIcon({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(
        icon,
        color: selected ? AppColors.primary : Colors.white70,
        size: 22,
      ),
    );
  }
}

class _CaptureNavigationRail extends StatelessWidget {
  final int selectedIndex;

  const _CaptureNavigationRail({required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      selectedIndex: selectedIndex,
      onDestinationSelected: (_) {},
      labelType: NavigationRailLabelType.all,
      backgroundColor: Colors.white,
      selectedIconTheme: const IconThemeData(color: AppColors.primary),
      selectedLabelTextStyle: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.bold,
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.camera_alt_outlined),
          selectedIcon: Icon(Icons.camera_alt),
          label: Text('Camera'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history),
          label: Text('History'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
      ],
    );
  }
}

void _showGallerySnack(BuildContext context) {
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Gallery picker opened')));
}

Future<void> _capturePhoto(
  BuildContext context,
  CaptureNotifier captureNotifier,
) async {
  final path = await captureNotifier.takePicture();
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Photo captured: $path')));
  }
}
