import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/chat/presentation/chat_screen.dart';

void main() {
  testWidgets(
    'ChatScreen renders initial context, messages, and handles send',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: ChatScreen())),
      );
      await tester.pumpAndSettle();

      // Context Card Assertions
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Oat Biscuits'), findsOneWidget);
      expect(find.text('94%'), findsOneWidget);

      // Initial Messages Assertions
      expect(find.text('Is it vegan?'), findsOneWidget);
      expect(find.text('Ingredients list no animal products.'), findsOneWidget);
      expect(find.text('Is it fresh?'), findsOneWidget);
      expect(
        find.text("I can't tell this from the image or data."),
        findsOneWidget,
      );

      // Suggested Pills Assertions
      expect(find.text('Allergens?'), findsOneWidget);
      expect(find.text('Compare'), findsOneWidget);

      // Tap 'Allergens?' suggested pill
      await tester.tap(find.text('Allergens?'));
      await tester.pump(); // Start loading
      await tester.pump(const Duration(milliseconds: 600)); // Finish mock delay
      await tester.pumpAndSettle();

      expect(
        find.text('Contains Wheat, Oats, and Tree Nuts (Almonds).'),
        findsOneWidget,
      );
    },
  );
}
