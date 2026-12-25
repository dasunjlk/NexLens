import 'dart:async';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';
import 'package:nexlens/features/capture/presentation/widgets/app_navigation.dart';
import 'package:nexlens/features/capture/presentation/widgets/camera_preview_stage.dart';
import 'package:nexlens/features/capture/presentation/widgets/camera_top_bar.dart';
import 'package:nexlens/features/capture/presentation/widgets/flash_button.dart';
import 'package:nexlens/features/capture/presentation/widgets/mode_selector.dart';
import 'package:nexlens/features/capture/presentation/widgets/shutter_controls.dart';
import 'package:nexlens/features/capture/providers/capture_provider.dart';

void main() {
  Future<void> pumpCapture(
    WidgetTester tester, {
    required Size size,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, padding: padding),
            child: const CaptureScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final acceptanceSizes = <(String, Size)>[
    ('phone portrait', const Size(360, 800)),
    ('phone landscape', const Size(800, 360)),
    ('tablet portrait medium', const Size(600, 960)),
    ('tablet landscape expanded', const Size(960, 600)),
    ('tablet portrait', const Size(820, 1180)),
    ('tablet landscape wide', const Size(1180, 820)),
    ('short split-screen phone', const Size(320, 240)),
    ('short split-screen medium', const Size(600, 320)),
    ('short split-screen expanded', const Size(840, 300)),
    ('phone landscape 740x360', const Size(740, 360)),
    ('phone landscape 640x320', const Size(640, 320)),
    ('phone landscape 915x412', const Size(915, 412)),
  ];

  for (final entry in acceptanceSizes) {
    testWidgets('CaptureScreen has no overflow on ${entry.$1}', (tester) async {
      await pumpCapture(tester, size: entry.$2);
      expect(tester.takeException(), isNull);
      expect(find.text('NexLens'), findsWidgets);
      expect(find.byType(ModeSelector), findsOneWidget);
      expect(find.byType(ShutterControls), findsOneWidget);
    });
  }

  testWidgets('phone portrait uses bottom NavigationBar', (tester) async {
    await pumpCapture(tester, size: const Size(360, 800));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(CaptureBottomNav), findsOneWidget);
  });

  testWidgets('system overlay is transparent with light status icons', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(360, 800));

    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
    );
    expect(region.value.statusBarColor, Colors.transparent);
    expect(region.value.statusBarIconBrightness, Brightness.light);
    expect(region.value.statusBarBrightness, Brightness.dark);
    expect(region.value.systemNavigationBarColor, Colors.transparent);
    expect(region.value.systemNavigationBarIconBrightness, Brightness.light);
    expect(region.value.systemNavigationBarContrastEnforced, isFalse);
  });

  testWidgets('camera preview displays initialization errors', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 300,
            child: CameraPreviewStage(cameraError: 'Camera unavailable.'),
          ),
        ),
      ),
    );

    expect(find.text('Camera unavailable.'), findsOneWidget);
    expect(find.byKey(const Key('viewfinder-reticle')), findsNothing);
  });

  testWidgets('phone landscape uses compact rail and side controls', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(800, 360));

    expect(
      find.byKey(const Key('app-navigation-rail-content')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('rail-destination-0')), findsOneWidget);
    expect(find.byKey(const Key('rail-destination-1')), findsOneWidget);
    expect(find.byKey(const Key('rail-destination-2')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    expect(
      find.byIcon(Icons.flash_on).evaluate().isNotEmpty ||
          find.byIcon(Icons.flash_off).evaluate().isNotEmpty,
      isTrue,
    );
  });

  testWidgets('landscape rail destinations keep navigation callbacks', (
    tester,
  ) async {
    int? selectedIndex;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(400, 400)),
          child: AppNavigation.rail(
            selectedIndex: 0,
            railMinWidth: 88,
            onTabSelected: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('rail-destination-2')));
    expect(selectedIndex, 2);
  });

  for (final size in [
    const Size(800, 360),
    const Size(740, 360),
    const Size(915, 412),
    const Size(640, 320),
  ]) {
    for (final padding in [
      EdgeInsets.zero,
      const EdgeInsets.fromLTRB(48, 24, 12, 24),
    ]) {
      testWidgets(
        'phone landscape panels balance at $size with insets $padding',
        (tester) async {
          await pumpCapture(tester, size: size, padding: padding);

          final rail = tester.getRect(find.byType(AppNavigation));
          final railContent = tester.getRect(
            find.byKey(const Key('app-navigation-rail-content')),
          );
          final rightPanel = tester.getRect(
            find.byKey(const Key('landscape-right-control-panel')),
          );
          final controls = tester.getRect(find.byType(ShutterControls));
          final preview = tester.getRect(find.byType(CameraPreviewStage));
          final topBar = tester.getRect(find.byType(CameraTopBar));
          final flash = tester.getRect(find.byType(FlashButton));
          final mode = tester.getRect(find.byType(ModeSelector));
          final reticle = tester.getRect(
            find.byKey(const Key('viewfinder-reticle')),
          );
          final gallery = tester.getRect(
            find.byKey(const Key('gallery-control')),
          );
          final shutter = tester.getRect(
            find.byKey(const Key('capture-shutter')),
          );
          final flip = tester.getRect(find.byKey(const Key('flip-control')));

          expect(rail.width, 88 + padding.left);
          expect(railContent.left, padding.left);
          expect(railContent.width, 88);
          expect(rightPanel.width, 88 + padding.right);
          expect(
            controls.center.dx,
            closeTo(rightPanel.center.dx - padding.right / 2, 1),
          );
          expect(shutter.size, const Size(64, 64));
          expect(gallery.size, const Size(48, 48));
          expect(flip.size, const Size(48, 48));
          expect(shutter.left - rightPanel.left, closeTo(12, 1));
          expect(
            rightPanel.right - shutter.right,
            closeTo(12 + padding.right, 1),
          );
          expect(shutter.top - gallery.bottom, greaterThanOrEqualTo(16));
          expect(flip.top - shutter.bottom, greaterThanOrEqualTo(16));
          expect(flash.size, const Size(44, 44));
          expect(flash.right, closeTo(preview.right - 16, 1));
          expect(preview.top, padding.top);
          expect(topBar.top, padding.top);
          expect(mode.bottom, closeTo(preview.bottom - padding.bottom - 12, 1));
          expect(reticle.top, greaterThanOrEqualTo(topBar.bottom));
          expect(reticle.bottom, lessThanOrEqualTo(mode.top));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final size in [
    const Size(800, 360),
    const Size(740, 360),
    const Size(640, 320),
    const Size(960, 600),
    const Size(1180, 820),
  ]) {
    testWidgets('landscape mode pill clears reticle at $size', (tester) async {
      await pumpCapture(tester, size: size);

      final previewRect = tester.getRect(find.byType(CameraPreviewStage));
      final modeRect = tester.getRect(find.byType(ModeSelector));
      final reticleRect = tester.getRect(
        find.byKey(const Key('viewfinder-reticle')),
      );

      expect(modeRect.center.dx, closeTo(previewRect.center.dx, 1));
      expect(previewRect.bottom - modeRect.bottom, closeTo(12, 1));
      expect(reticleRect.center.dx, closeTo(previewRect.center.dx, 1));
      expect(reticleRect.center.dy, closeTo(previewRect.center.dy, 1));
      expect(reticleRect.bottom, lessThan(modeRect.top));
      expect(
        reticleRect.top,
        greaterThanOrEqualTo(tester.getRect(find.byType(CameraTopBar)).bottom),
      );
      expect(
        tester.widget<ModeSelector>(find.byType(ModeSelector)).direction,
        Axis.horizontal,
      );
    });
  }

  testWidgets('tablet portrait reuses portrait bottom navigation', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(820, 1180));

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(CaptureBottomNav), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.getRect(find.byType(CaptureBottomNav)).bottom, 1180);
  });

  testWidgets('tablet landscape reuses compact landscape navigation', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(1180, 820));

    expect(
      find.byKey(const Key('app-navigation-rail-content')),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
    final railRect = tester.getRect(find.byType(AppNavigation));
    final railContentRect = tester.getRect(
      find.byKey(const Key('app-navigation-rail-content')),
    );
    expect(railRect.top, 0);
    expect(railRect.bottom, 820);
    expect(railContentRect.width, 80);
    expect(find.text('NexLens'), findsOneWidget);
    expect(find.byType(ModeSelector), findsOneWidget);
    expect(
      tester.widget<ModeSelector>(find.byType(ModeSelector)).direction,
      Axis.horizontal,
    );
  });

  testWidgets('tablet portrait control pill stays constrained', (tester) async {
    await pumpCapture(tester, size: const Size(820, 1180));

    expect(
      tester.getRect(find.byType(ModeSelector)).width,
      lessThanOrEqualTo(360),
    );
    expect(
      tester.widget<ShutterControls>(find.byType(ShutterControls)).large,
      isTrue,
    );
  });

  testWidgets('landscape panels keep backgrounds to edges with cutouts', (
    tester,
  ) async {
    const size = Size(1180, 820);
    const padding = EdgeInsets.fromLTRB(18, 30, 20, 28);
    await pumpCapture(tester, size: size, padding: padding);

    final railRect = tester.getRect(find.byType(AppNavigation));
    final modeRect = tester.getRect(find.byType(ModeSelector));
    final controlsRect = tester.getRect(find.byType(ShutterControls));
    final previewRect = tester.getRect(find.byType(CameraPreviewStage));

    expect(railRect.left, 0);
    expect(railRect.top, 0);
    expect(railRect.bottom, size.height);
    expect(railRect.width, 80 + padding.left);
    final railContentRect = tester.getRect(
      find.byKey(const Key('app-navigation-rail-content')),
    );
    expect(railContentRect.left, padding.left);
    expect(railContentRect.width, 80);
    expect(
      tester.getRect(find.byKey(const Key('rail-destination-0'))).center.dx,
      closeTo(railContentRect.center.dx, 1),
    );
    expect(controlsRect.top, greaterThanOrEqualTo(padding.top));
    expect(
      controlsRect.bottom,
      lessThanOrEqualTo(size.height - padding.bottom),
    );
    expect(
      tester
          .getRect(find.byKey(const Key('landscape-right-control-panel')))
          .width,
      80 + padding.right,
    );
    expect(previewRect.bottom - modeRect.bottom, padding.bottom + 12);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phone side panels add cutout insets outside equal content widths',
    (tester) async {
      const size = Size(800, 360);
      const padding = EdgeInsets.fromLTRB(50, 24, 0, 24);
      await pumpCapture(tester, size: size, padding: padding);

      final railBackground = tester.getRect(find.byType(AppNavigation));
      final railContent = tester.getRect(
        find.byKey(const Key('app-navigation-rail-content')),
      );
      final rightPanel = tester.getRect(
        find.byKey(const Key('landscape-right-control-panel')),
      );
      final controls = tester.getRect(find.byType(ShutterControls));
      final shutter = tester.getRect(find.byKey(const Key('capture-shutter')));

      expect(railBackground.width, 88 + padding.left);
      expect(railContent.left, padding.left);
      expect(railContent.width, 88);
      final railPill = tester.getRect(
        find.byKey(const Key('rail-destination-0')),
      );
      expect(railPill.size, const Size(56, 32));
      expect(railPill.center.dx, closeTo(railContent.center.dx, 1));
      expect(rightPanel.width, 88 + padding.right);
      expect(controls.width, 88);
      expect(shutter.size, const Size(64, 64));
      expect(shutter.center.dx, closeTo(size.width - 44, 1));
      expect(
        tester.getRect(find.byKey(const Key('gallery-control'))).size,
        const Size(48, 48),
      );
      expect(
        tester.getRect(find.byKey(const Key('flip-control'))).size,
        const Size(48, 48),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('portrait bottom navigation fills gesture inset', (tester) async {
    const size = Size(820, 1180);
    const padding = EdgeInsets.fromLTRB(18, 30, 20, 28);
    await pumpCapture(tester, size: size, padding: padding);

    expect(tester.getRect(find.byType(CaptureBottomNav)).bottom, size.height);
    expect(
      tester.getRect(find.byType(NavigationBar)).bottom,
      size.height - padding.bottom,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shutter tap reports unavailable camera', (tester) async {
    await pumpCapture(tester, size: const Size(360, 800));

    await tester.tap(find.byKey(const Key('capture-shutter')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Camera is not ready.'), findsOneWidget);
    expect(find.textContaining('Photo captured:'), findsNothing);
  });

  testWidgets('flash tap reports unavailable camera without changing state', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(360, 800));

    await tester.tap(find.byType(FlashButton));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Camera is not ready.'), findsOneWidget);
    expect(find.byIcon(Icons.flash_off), findsOneWidget);
    expect(find.byIcon(Icons.flash_on), findsNothing);
  });

  testWidgets('gallery button invokes gallery picker without stub snackbar', (
    tester,
  ) async {
    var pickerCalls = 0;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryImagePickerProvider.overrideWithValue(() async {
            pickerCalls++;
            return null;
          }),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: Size(360, 800)),
            child: CaptureScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final galleryInkWell = tester.widget<InkWell>(
      find.descendant(
        of: find.byKey(const Key('gallery-control')),
        matching: find.byType(InkWell),
      ),
    );
    expect(galleryInkWell.onTap, isNotNull);

    await tester.tap(find.byKey(const Key('gallery-control')));
    await tester.pumpAndSettle();

    expect(pickerCalls, 1);
    expect(find.text('Gallery picker opened'), findsNothing);
  });

  testWidgets(
    'CaptureScreen pauses camera on background and re-initializes on resume',
    (tester) async {
      final originalPlatform = CameraPlatform.instance;
      final fakePlatform = _LifecycleFakeCameraPlatform();
      CameraPlatform.instance = fakePlatform;
      addTearDown(() => CameraPlatform.instance = originalPlatform);

      await pumpCapture(tester, size: const Size(360, 800));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CaptureScreen)),
      );

      expect(fakePlatform.createCount, 1);
      expect(container.read(captureProvider).isCameraInitialized, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();

      expect(fakePlatform.disposeCount, 1);
      expect(container.read(captureProvider).isCameraInitialized, isFalse);
      expect(container.read(captureProvider).controller, isNull);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(fakePlatform.createCount, 2);
      expect(container.read(captureProvider).isCameraInitialized, isTrue);
      expect(container.read(captureProvider).controller, isNotNull);
    },
  );
}

class _LifecycleFakeCameraPlatform extends CameraPlatform {
  int createCount = 0;
  int disposeCount = 0;
  int _nextId = 1;

  final _initializedController =
      StreamController<CameraInitializedEvent>.broadcast();
  final _closingController = StreamController<CameraClosingEvent>.broadcast();
  final _errorController = StreamController<CameraErrorEvent>.broadcast();
  final _orientationController =
      StreamController<DeviceOrientationChangedEvent>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'back',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings? mediaSettings,
  ) async {
    createCount++;
    return _nextId++;
  }

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    _initializedController.add(
      CameraInitializedEvent(
        cameraId,
        1920,
        1080,
        ExposureMode.auto,
        true,
        FocusMode.auto,
        true,
      ),
    );
  }

  @override
  Widget buildPreview(int cameraId) => const SizedBox.expand();

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      _initializedController.stream.where((e) => e.cameraId == cameraId);

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      _closingController.stream.where((e) => e.cameraId == cameraId);

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      _errorController.stream.where((e) => e.cameraId == cameraId);

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      _orientationController.stream;

  @override
  Future<void> dispose(int cameraId) async {
    disposeCount++;
  }
}
