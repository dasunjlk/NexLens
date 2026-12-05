import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/core/theme/app_theme.dart';
import 'package:nexlens/features/chat/presentation/chat_screen.dart';

void main() {
  testWidgets(
    'ChatScreen renders initial context, messages, and handles pill tap',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ChatScreen(),
          ),
        ),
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
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(
        find.text('Contains Wheat, Oats, and Tree Nuts (Almonds).'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ChatScreen sends typed message, ignores whitespace, and supports dark theme',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ChatScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Whitespace-only input should be ignored
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Valid typed query via send button
      await tester.enterText(find.byType(TextField), 'Fiber content?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(find.text('Fiber content?'), findsOneWidget);
      expect(
        find.text(
          'Based on the scanned item data: Fiber content? is supported.',
        ),
        findsOneWidget,
      );
    },
  );
}
