import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/features/splash/presentation/splash_screen.dart';

void main() {
  Future<void> pumpSplash(WidgetTester tester, {required Size size}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SplashScreen())),
    );
  }

  for (final entry in <(String, Size)>[
    ('phone portrait', const Size(400, 800)),
    ('phone landscape', const Size(800, 400)),
    ('tablet portrait', const Size(800, 1200)),
    ('tablet landscape', const Size(1200, 800)),
  ]) {
    testWidgets('SplashScreen renders branding and progress on ${entry.$1}', (
      tester,
    ) async {
      await pumpSplash(tester, size: entry.$2);

      expect(find.text('NexLens'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
    });
  }
}
