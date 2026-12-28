import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/core/theme/app_theme.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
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

  testWidgets('ResultScreen binds live text, equation and product results', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: UnifiedResult(
            domain: RecognitionDomain.text,
            label: 'Live OCR',
            payload: const {
              'transcription': 'Live transcription from OCR',
              'summary': 'Live summary text',
              'explanation': 'Live explanation text',
              'detected_languages': ['English'],
            },
            confidence: 0.98,
            warnings: const [
              'Handwritten text is not supported; results may be incomplete or inaccurate.',
            ],
            dataSource: SourceAttribution(
              sourceName: 'On-device OCR',
              sourceType: 'on_device_ocr',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('text-result-warnings-banner')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Handwritten text is not supported; results may be incomplete or inaccurate.',
      ),
      findsOneWidget,
    );
    expect(find.text('Live transcription from OCR'), findsOneWidget);
    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(find.text('Live summary text'), findsOneWidget);
    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();
    expect(find.text('Live explanation text'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: UnifiedResult(
            domain: RecognitionDomain.equation,
            label: 'x + 2 = 5',
            payload: const {
              'parsed_expression': 'x + 2 = 5',
              'answer': 'x = 3',
              'steps': [
                {
                  'title': 'Subtract 2',
                  'detail': 'Subtract 2 from both sides.',
                  'math': 'x = 3',
                },
              ],
            },
            confidence: 0.96,
            dataSource: SourceAttribution(
              sourceName: 'SymPy',
              sourceType: 'symbolic_solver',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('x + 2 = 5'), findsOneWidget);
    expect(find.text('Subtract 2 from both sides.'), findsOneWidget);
    expect(find.text('x = 3'), findsWidgets);

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: UnifiedResult(
            domain: RecognitionDomain.packagedProduct,
            label: 'Live Product',
            payload: const {
              'lookup_type': 'product',
              'barcode': '1234567890123',
              'name': 'Live Product',
              'brand': 'Live Brand',
              'nutrition': {
                'energy-kcal_100g': 250,
                'sugars_100g': 12,
                'proteins_100g': 8,
                'sodium_100g': 0.2,
              },
            },
            confidence: 0.95,
            dataSource: SourceAttribution(
              sourceName: 'Open Food Facts',
              sourceType: 'database',
              reference: 'https://example.test/product',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Live Product'), findsOneWidget);
    expect(find.text('Packaged product'), findsOneWidget);
    expect(find.text('Live Brand · 1234567890123'), findsOneWidget);
    expect(find.text('250 kcal'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          result: UnifiedResult(
            domain: RecognitionDomain.packagedProduct,
            label: 'Clean Code',
            payload: const {
              'lookup_type': 'publication',
              'isbn': '9780132350884',
              'title': 'Clean Code',
              'authors': ['Robert C. Martin'],
              'publish_date': '2008',
            },
            confidence: 0.94,
            dataSource: SourceAttribution(
              sourceName: 'Open Library',
              sourceType: 'database',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Clean Code'), findsOneWidget);
    expect(find.text('Publication'), findsOneWidget);
    expect(find.text('Open Library · 2008'), findsOneWidget);
    expect(find.text('Robert C. Martin · 9780132350884'), findsOneWidget);
    expect(find.text('Energy'), findsNothing);
  });

  testWidgets(
    'ProductResultCard displays ingredients and publisher when present',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: UnifiedResult(
              domain: RecognitionDomain.packagedProduct,
              label: 'Oat Biscuits',
              payload: const {
                'lookup_type': 'product',
                'barcode': '1234567890123',
                'name': 'Oat Biscuits',
                'brand': 'Oatie',
                'ingredients': 'Wholegrain oats, sugar, vegetable oil',
              },
              confidence: 0.95,
              dataSource: SourceAttribution(
                sourceName: 'Open Food Facts',
                sourceType: 'database',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('INGREDIENTS'), findsOneWidget);
      expect(
        find.text('Wholegrain oats, sugar, vegetable oil'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: UnifiedResult(
              domain: RecognitionDomain.packagedProduct,
              label: 'Clean Code',
              payload: const {
                'lookup_type': 'publication',
                'isbn': '9780132350884',
                'title': 'Clean Code',
                'authors': ['Robert C. Martin'],
                'publisher': 'Prentice Hall',
                'publish_date': '2008',
              },
              confidence: 0.94,
              dataSource: SourceAttribution(
                sourceName: 'Open Library',
                sourceType: 'database',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PUBLISHER'), findsOneWidget);
      expect(find.text('Prentice Hall'), findsOneWidget);
      expect(find.text('INGREDIENTS'), findsNothing);
    },
  );

  testWidgets(
    'ResultScreen uses dark theme colorScheme tokens for product, text, and equation',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final darkTheme = AppTheme.darkTheme;

      // Product Domain in Dark Mode
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.dark,
          home: const ResultScreen(domain: ResultDomain.product),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final topBarTitle = tester.widget<Text>(find.text('Result'));
      expect(topBarTitle.style?.color, darkTheme.colorScheme.onSurface);

      final productTitle = tester.widget<Text>(find.text('Oat Biscuits 200 g'));
      expect(productTitle.style?.color, darkTheme.colorScheme.onSurface);

      final energyText = tester.widget<Text>(find.text('452 kcal'));
      expect(energyText.style?.color, darkTheme.colorScheme.onSurface);

      // Text Domain in Dark Mode
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.dark,
          home: const ResultScreen(domain: ResultDomain.text),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Transcript'), findsOneWidget);

      // Equation Domain in Dark Mode
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.dark,
          home: const ResultScreen(domain: ResultDomain.equation),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final chevron = tester.widget<Icon>(
        find.byIcon(Icons.chevron_right).first,
      );
      expect(chevron.color, darkTheme.colorScheme.onSurfaceVariant);
    },
  );
}
