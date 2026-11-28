import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';
import 'package:nexlens/features/capture/presentation/widgets/capture_bottom_nav.dart';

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

  testWidgets('CaptureScreen phone portrait shows bottom nav and mode pills', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(400, 800));

    expect(find.text('NexLens'), findsOneWidget);
    expect(find.text('Single'), findsOneWidget);
    expect(find.byType(CaptureBottomNav), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CaptureScreen phone landscape moves controls off the bottom nav',
    (tester) async {
      await pumpCapture(tester, size: const Size(800, 400));

      expect(find.text('NexLens'), findsOneWidget);
      expect(find.text('Single'), findsOneWidget);
      expect(find.byType(CaptureBottomNav), findsNothing);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('CaptureScreen tablet portrait uses navigation rail', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(800, 1200));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(CaptureBottomNav), findsNothing);
    expect(find.text('Single'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CaptureScreen tablet landscape places controls beside preview', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(1200, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(CaptureBottomNav), findsNothing);
    expect(find.text('NexLens'), findsWidgets);
    expect(find.text('Single'), findsWidgets);
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CaptureScreen shutter tap shows capture snackbar', (
    tester,
  ) async {
    await pumpCapture(tester, size: const Size(400, 800));

    await tester.tap(find.byKey(const Key('capture-shutter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.textContaining('Photo captured:'), findsOneWidget);
  });
}
