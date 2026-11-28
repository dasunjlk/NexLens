import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/responsive_layout.dart';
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
        mobile: Column(
          children: [
            CaptureHeader(
              onFlashToggle: captureNotifier.toggleFlash,
              isFlashOn: captureState.isFlashOn,
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: Colors.grey[900],
                    child: const Center(
                      child: Icon(
                        Icons.camera,
                        size: 64,
                        color: Colors.white24,
                      ),
                    ),
                  ),
                  const ViewfinderOverlay(),
                  Positioned(
                    bottom: AppSpacing.md,
                    left: 0,
                    right: 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CaptureModePills(
                          activeMode: captureState.activeMode,
                          onModeSelected: captureNotifier.setMode,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        CaptureActionBar(
                          isCapturing: captureState.isCapturing,
                          onGalleryTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Gallery picker opened'),
                              ),
                            );
                          },
                          onShutterTap: () async {
                            final path = await captureNotifier.takePicture();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Photo captured: $path'),
                                ),
                              );
                            }
                          },
                          onSwitchCameraTap: captureNotifier.switchCamera,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            CaptureBottomNav(selectedIndex: 0, onTabSelected: (index) {}),
          ],
        ),
      ),
    );
  }
}
