import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/features/result/presentation/result_screen.dart';

void main() {
  testWidgets('ResultScreen renders domain cards without overflow on phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Product Domain
    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(domain: ResultDomain.product)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Result'), findsOneWidget);
    expect(find.text('Oat Biscuits 200 g'), findsOneWidget);
    expect(find.text('452 kcal'), findsOneWidget);

    // Text Domain
    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(domain: ResultDomain.text)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Transcript'), findsOneWidget);
    expect(find.text('Explain'), findsOneWidget);

    // Equation Domain
    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(domain: ResultDomain.equation)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Looks right — Solve'), findsOneWidget);

    // Food Domain
    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(domain: ResultDomain.food)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Likely: Chicken kottu'), findsOneWidget);
    expect(find.text('ESTIMATED NUTRITION'), findsOneWidget);

    // Flora Domain
    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(domain: ResultDomain.flora)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Top matches shown.'), findsOneWidget);
    expect(find.text('Family: Araceae · Genus: Monstera'), findsOneWidget);
  });

  testWidgets('ResultScreen renders cleanly on tablet viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(domain: ResultDomain.product)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Result'), findsOneWidget);
    expect(find.text('Oat Biscuits 200 g'), findsOneWidget);
  });
}
