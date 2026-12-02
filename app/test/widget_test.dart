import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/main.dart';

void main() {
  testWidgets('NexLensApp renders the result screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: NexLensApp()));
    expect(find.text('Result'), findsOneWidget);
    expect(find.text('Likely: Chicken kottu'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
