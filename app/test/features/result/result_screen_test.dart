import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/core/theme/app_theme.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/recognition/domain/recognition_state.dart';
import 'package:nexlens/features/recognition/presentation/widgets/uncertainty_dialog.dart';
import 'package:nexlens/features/recognition/providers/recognition_provider.dart';
import 'package:nexlens/features/result/domain/mock_result_data.dart';
import 'package:nexlens/features/result/presentation/result_screen.dart';
import 'package:nexlens/features/result/presentation/widgets/equation_result_card.dart';
import 'package:nexlens/features/result/presentation/widgets/flora_fauna_result_card.dart';
import 'package:nexlens/features/result/presentation/widgets/food_result_card.dart';
import 'package:nexlens/features/result/presentation/widgets/product_result_card.dart';
import 'package:nexlens/features/result/presentation/widgets/text_result_card.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';

UnifiedResult _productFixture() {
  return UnifiedResult(
    domain: RecognitionDomain.packagedProduct,
    label: 'Oat Biscuits 200 g',
    payload: const {
      'lookup_type': 'product',
      'barcode': '4006381333931',
      'name': 'Oat Biscuits 200 g',
      'brand': 'Oatie Crunch',
      'nutrition': {
        'energy-kcal_100g': 452,
        'sugars_100g': 18,
        'proteins_100g': 6,
        'sodium_100g': 0.4,
      },
    },
    confidence: 0.95,
    dataSource: SourceAttribution(
      sourceName: 'Open Food Facts',
      sourceType: 'database',
    ),
  );
}

UnifiedResult _textFixture() {
  return UnifiedResult(
    domain: RecognitionDomain.text,
    label: 'Sample notice',
    payload: const {
      'transcription': 'Fixture notice text for testing.',
      'detected_languages': ['English'],
    },
    confidence: 0.98,
    dataSource: SourceAttribution(
      sourceName: 'On-device OCR',
      sourceType: 'on_device_ocr',
    ),
  );
}

UnifiedResult _equationFixture() {
  return UnifiedResult(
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
  );
}

void main() {
  testWidgets('ResultScreen renders domain cards without overflow on phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Product Domain
    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: _productFixture())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Result'), findsOneWidget);
    expect(find.text('Oat Biscuits 200 g'), findsOneWidget);
    expect(find.text('452 kcal'), findsOneWidget);

    // Text Domain
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: ResultScreen(result: _textFixture())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Transcript'), findsOneWidget);
    expect(find.text('Explain'), findsOneWidget);

    // Equation Domain
    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: _equationFixture())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Looks right — Solve'), findsOneWidget);

    // Food Domain with explicit fixture
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FoodResultCard(
              data: MockFoodData(
                title: 'Fixture Dish',
                domainLabel: 'Prepared food',
                alternatives: ['Alt Dish'],
                estimatedIngredients: ['Rice'],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fixture Dish'), findsOneWidget);
    expect(find.text('ESTIMATED NUTRITION'), findsOneWidget);

    // Flora Domain with explicit fixture
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FloraFaunaResultCard(
              data: MockFloraData(
                domainLabel: 'Flora',
                provider: 'Pl@ntNet',
                speciesMatches: [
                  {
                    'name': 'Fixture plant',
                    'percentage': 0.5,
                    'percentText': '50%',
                  },
                ],
                careNote: 'Fixture care note.',
                taxonomy: 'Family: Fixture · Genus: Plant',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Top matches shown.'), findsOneWidget);
    expect(find.text('Family: Fixture · Genus: Plant'), findsOneWidget);
  });

  testWidgets('ResultScreen renders cleanly on tablet viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: ResultScreen(result: _productFixture())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Result'), findsOneWidget);
    expect(find.text('Oat Biscuits 200 g'), findsOneWidget);
  });

  testWidgets(
    'ResultScreen and result cards render empty state instead of mock data when result is null',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ResultScreen()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-empty-state')), findsOneWidget);
      expect(find.text('No result available'), findsOneWidget);
      expect(find.text('Oat Biscuits 200 g'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ProductResultCard())),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-empty-state')), findsOneWidget);
      expect(find.text('Oat Biscuits 200 g'), findsNothing);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: TextResultCard())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-empty-state')), findsOneWidget);
      expect(find.textContaining('water supply'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: EquationResultCard())),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-empty-state')), findsOneWidget);
      expect(find.text('∫₀³ x² dx'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: FoodResultCard())),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-empty-state')), findsOneWidget);
      expect(find.textContaining('Chicken kottu'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: FloraFaunaResultCard())),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-empty-state')), findsOneWidget);
      expect(find.textContaining('Monstera deliciosa'), findsNothing);
    },
  );

  testWidgets('ResultScreen binds live text, equation and product results', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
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
    'tapping Edit on equation card opens pre-filled dialog, fires callback, and updates result',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      String? capturedEditedExpression;

      final initialResult = UnifiedResult(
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
          sourceName: 'gemini+sympy',
          sourceType: 'vision_llm+symbolic_solver',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ResultScreen(
            result: initialResult,
            onEditEquation: (edited) async {
              capturedEditedExpression = edited;
              return UnifiedResult(
                domain: RecognitionDomain.equation,
                label: edited,
                payload: {
                  'parsed_expression': edited,
                  'answer': 'x = 2',
                  'steps': const [
                    {
                      'title': 'Subtract 3',
                      'detail': 'Subtract 3 from both sides.',
                      'math': '3x = 6',
                    },
                    {
                      'title': 'Divide by 3',
                      'detail': 'Divide both sides by 3.',
                      'math': 'x = 2',
                    },
                  ],
                },
                confidence: 0.95,
                dataSource: SourceAttribution(
                  sourceName: 'text_context+sympy',
                  sourceType: 'text_input+symbolic_solver',
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('x + 2 = 5'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      final inputFinder = find.byKey(const Key('equation-edit-input'));
      expect(inputFinder, findsOneWidget);
      final textField = tester.widget<TextField>(inputFinder);
      expect(textField.controller?.text, 'x + 2 = 5');

      await tester.enterText(inputFinder, '3x + 3 = 9');
      await tester.tap(find.byKey(const Key('equation-edit-submit')));
      await tester.pumpAndSettle();

      expect(capturedEditedExpression, '3x + 3 = 9');
      expect(find.text('3x + 3 = 9'), findsOneWidget);
      expect(find.text('Subtract 3 from both sides.'), findsOneWidget);
      expect(find.text('x = 2'), findsWidgets);
    },
  );

  testWidgets(
    'ResultScreen wires equation edit through RecognitionNotifier with user_edited flag',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Map<String, Object?>? capturedRequestBody;
      final mockHttpClient = MockClient((request) async {
        capturedRequestBody = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(
          jsonEncode({
            'action': 'auto_dispatch',
            'router_output': {
              'strategy': 'manual_override',
              'candidates': [
                {'domain': 'equation', 'confidence': 1.0},
              ],
              'selected_domains': ['equation'],
              'threshold': 0.5,
              'unresolved': false,
              'general_description_fallback': false,
            },
            'prompt_candidates': [],
            'general_description_fallback': false,
            'results': {
              'equation': {
                'domain': 'equation',
                'entity': '3x + 3 = 9',
                'label': '3x + 3 = 9',
                'payload': {
                  'parsed_expression': '3x + 3 = 9',
                  'answer': 'x = 2',
                  'steps': [
                    {
                      'title': 'Divide by 3',
                      'detail': 'Solve for x.',
                      'math': 'x = 2',
                    },
                  ],
                },
                'confidence': 0.95,
                'data_source': {
                  'source_name': 'text_context+sympy',
                  'source_type': 'text_input+symbolic_solver',
                },
                'unresolved': false,
              },
            },
            'errors': {},
          }),
          200,
        );
      });

      final apiClient = RecognitionApiClient(
        baseUrl: 'https://api.example.test',
        httpClient: mockHttpClient,
        accessTokenProvider: () => 'test-token',
      );
      addTearDown(apiClient.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recognitionApiClientProvider.overrideWithValue(apiClient),
          ],
          child: MaterialApp(
            home: ResultScreen(
              result: UnifiedResult(
                domain: RecognitionDomain.equation,
                label: 'x + 2 = 5',
                payload: const {
                  'parsed_expression': 'x + 2 = 5',
                  'answer': 'x = 3',
                  'steps': [],
                },
                confidence: 0.9,
                dataSource: SourceAttribution(
                  sourceName: 'gemini+sympy',
                  sourceType: 'vision_llm+symbolic_solver',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('equation-edit-input')),
        '3x + 3 = 9',
      );
      await tester.tap(find.byKey(const Key('equation-edit-submit')));
      await tester.pumpAndSettle();

      expect(capturedRequestBody, isNotNull);
      expect(capturedRequestBody!['override_domain'], 'equation');
      final input = capturedRequestBody!['input'] as Map<String, Object?>;
      final contextMap = input['context'] as Map<String, Object?>;
      expect(contextMap['text_context'], '3x + 3 = 9');
      final metadata = contextMap['metadata'] as Map<String, Object?>;
      expect(metadata['user_edited'], isTrue);
      expect(metadata.containsKey('image_base64'), isFalse);

      expect(find.text('3x + 3 = 9'), findsOneWidget);
      expect(find.text('Solve for x.'), findsOneWidget);
      expect(find.text('x = 2'), findsWidgets);
    },
  );

  testWidgets(
    'EquationResultCard displays no chevron_right icon on step rows',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: EquationResultCard(
                result: UnifiedResult(
                  domain: RecognitionDomain.equation,
                  label: '2x + 3 = 7',
                  payload: const {
                    'parsed_expression': '2x + 3 = 7',
                    'answer': 'x = 2',
                    'steps': [
                      {
                        'title': 'Subtract 3',
                        'detail': 'Subtract 3 from both sides.',
                        'math': '2x = 4',
                      },
                      {
                        'title': 'Divide by 2',
                        'detail': 'Divide both sides by 2.',
                        'math': 'x = 2',
                      },
                    ],
                  },
                  confidence: 0.97,
                  dataSource: SourceAttribution(
                    sourceName: 'SymPy',
                    sourceType: 'symbolic_solver',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EquationResultCard), findsOneWidget);
      expect(find.text('Subtract 3 from both sides.'), findsOneWidget);
      expect(find.text('Divide both sides by 2.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(EquationResultCard),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );
    },
  );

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
          home: ResultScreen(result: _productFixture()),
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
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: darkTheme,
            themeMode: ThemeMode.dark,
            home: ResultScreen(result: _textFixture()),
          ),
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
          home: ResultScreen(result: _equationFixture()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    },
  );

  testWidgets(
    'ResultScreen switches domain via overflow menu, re-invokes with overrideDomain, and logs overridden == true',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final notifier = _OverrideTestRecognitionNotifier();
      final container = ProviderContainer(
        overrides: [recognitionProvider.overrideWith(() => notifier)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: ResultScreen(
              imagePath: 'capture.jpg',
              result: UnifiedResult(
                domain: RecognitionDomain.text,
                label: 'Misclassified Text',
                payload: const {'transcription': 'x + 2 = 5'},
                confidence: 0.72,
                dataSource: SourceAttribution(
                  sourceName: 'On-device OCR',
                  sourceType: 'on_device_ocr',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Transcript'), findsOneWidget);

      await tester.tap(find.byKey(const Key('result-overflow-menu')));
      await tester.pumpAndSettle();

      expect(find.text('Wrong type? Switch domain'), findsOneWidget);
      await tester.tap(find.byKey(const Key('result-switch-domain-item')));
      await tester.pumpAndSettle();

      expect(find.byType(UncertaintyDialog), findsOneWidget);
      await tester.tap(find.text('Equation'));
      await tester.pumpAndSettle();

      expect(notifier.lastImagePath, 'capture.jpg');
      expect(notifier.lastOverrideDomain, RecognitionDomain.equation);
      expect(
        container.read(recognitionProvider).lastRoutingLog?.overridden,
        isTrue,
      );
      expect(find.text('x + 2 = 5'), findsOneWidget);
      expect(find.text('Subtract 2 from both sides.'), findsOneWidget);
    },
  );

  testWidgets(
    'EquationResultCard renders long step math without overflow at 360x640',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: EquationResultCard(
                result: UnifiedResult(
                  domain: RecognitionDomain.equation,
                  label: 'x^4 + 4*x^3*y + 6*x^2*y^2 + 4*x*y^3 + y^4 = 0',
                  payload: const {
                    'parsed_expression': 'x = 12/(2*y + 3)',
                    'answer': 'x = 12/(2*y + 3)',
                    'steps': [
                      {
                        'step': 1,
                        'detail': 'Expand polynomial expression completely',
                        'math': 'x^4+4*x^3*y+6*x^2*y^2+4*x*y^3+y^4=0',
                      },
                      {
                        'step': 2,
                        'detail': 'Isolate variable on the left side',
                        'math': 'x = 12/(2*y + 3) + (4*z - 7)/(5*w + 1)',
                      },
                    ],
                  },
                  confidence: 0.95,
                  dataSource: SourceAttribution(
                    sourceName: 'SymPy',
                    sourceType: 'symbolic_solver',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Step 1'), findsOneWidget);
      expect(find.text('Step 2'), findsOneWidget);
      expect(find.text('x^4+4*x^3*y+6*x^2*y^2+4*x*y^3+y^4=0'), findsOneWidget);
    },
  );

  test(
    'MockEquationData.fromResult formats integer step fallback as Step N',
    () {
      final result = UnifiedResult(
        domain: RecognitionDomain.equation,
        label: 'x = 2',
        payload: const {
          'parsed_expression': '2*x = 4',
          'answer': 'x = 2',
          'steps': [
            {'step': 2, 'math': 'x = 2'},
            {'step': '3', 'math': 'y = 4'},
            {'step': '   ', 'math': 'z = 1'},
          ],
        },
        confidence: 0.97,
        dataSource: SourceAttribution(
          sourceName: 'SymPy',
          sourceType: 'symbolic_solver',
        ),
      );

      final data = MockEquationData.fromResult(result);

      expect(data.solutionSteps, hasLength(3));
      expect(data.solutionSteps[0]['step'], 'Step 2');
      expect(data.solutionSteps[0]['math'], 'x = 2');
      expect(data.solutionSteps[1]['step'], 'Step 3');
      expect(data.solutionSteps[2]['step'], 'Solution step');
    },
  );
}

class _OverrideTestRecognitionNotifier extends RecognitionNotifier {
  String? lastImagePath;
  RecognitionDomain? lastOverrideDomain;

  @override
  RecognitionState build() => const RecognitionState();

  @override
  Future<void> recognizeImage(
    String imagePath, {
    RecognitionDomain? overrideDomain,
  }) async {
    lastImagePath = imagePath;
    lastOverrideDomain = overrideDomain;
    final updatedResult = UnifiedResult(
      domain: overrideDomain ?? RecognitionDomain.equation,
      label: 'Equation',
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
      confidence: 1.0,
      dataSource: SourceAttribution(sourceName: 'SymPy', sourceType: 'solver'),
    );
    final log = RoutingDecisionLog(
      strategy: RouterStrategy.manualOverride,
      topConfidence: 1.0,
      threshold: 0.5,
      action: RoutingAction.autoDispatch,
      selectedDomains: [overrideDomain ?? RecognitionDomain.equation],
      overridden: overrideDomain != null,
    );
    state = state.copyWith(
      capturedImagePath: imagePath,
      activeResult: updatedResult,
      routingLogs: [...state.routingLogs, log],
    );
  }
}
