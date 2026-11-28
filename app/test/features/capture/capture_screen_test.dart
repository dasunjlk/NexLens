import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';

void main() {
  testWidgets(
    'CaptureScreen renders NexLens header, viewfinder, mode pills, and bottom nav',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: CaptureScreen())),
      );

      expect(find.text('NexLens'), findsOneWidget);
      expect(find.text('Single'), findsOneWidget);
      expect(find.text('Multi'), findsOneWidget);
      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
    },
  );
}
