import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';
import 'package:nexlens/features/capture/presentation/widgets/app_navigation.dart';
import 'package:nexlens/features/capture/presentation/widgets/mode_selector.dart';
import 'package:nexlens/features/capture/presentation/widgets/shutter_controls.dart';

void main() {
  Future<void> pumpCapture(WidgetTester tester, {required Size size}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CaptureScreen())),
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

  testWidgets('phone landscape uses compact rail and side controls', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(800, 360));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    expect(
      find.byIcon(Icons.flash_on).evaluate().isNotEmpty ||
          find.byIcon(Icons.flash_off).evaluate().isNotEmpty,
      isTrue,
    );
  });

  testWidgets('tablet portrait uses labeled navigation rail', (tester) async {
    await pumpCapture(tester, size: const Size(820, 1180));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Camera'), findsOneWidget);
  });

  testWidgets('tablet landscape keeps title/flash on preview overlay', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(1180, 820));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('NexLens'), findsOneWidget);
    expect(find.byType(ModeSelector), findsOneWidget);
  });

  testWidgets('shutter tap shows capture snackbar', (tester) async {
    await pumpCapture(tester, size: const Size(360, 800));

    await tester.tap(find.byKey(const Key('capture-shutter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.textContaining('Photo captured:'), findsOneWidget);
  });
}
