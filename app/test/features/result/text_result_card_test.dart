import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/data/remote/gemini_api_client.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/result/presentation/widgets/text_result_card.dart';
import 'package:nexlens/features/text/pipeline/models/explanation_result.dart';
import 'package:nexlens/features/text/pipeline/providers/text_pipeline_providers.dart';
import 'package:nexlens/features/text/pipeline/services/explanation_service.dart';

class _FakeExplanationService extends ExplanationService {
  _FakeExplanationService({required this.onExplain})
    : super(
        geminiApiClient: GeminiApiClient(
          baseUri: Uri.parse('https://example.test'),
          accessTokenProvider: () => 'test-token',
        ),
      );

  final Future<ExplanationResult> Function(String text) onExplain;
  final List<String> calls = <String>[];

  @override
  Future<ExplanationResult> explain(String text) {
    calls.add(text);
    return onExplain(text);
  }
}

UnifiedResult _buildTextResult({
  String transcription = 'Water supply maintenance on Saturday.',
  String? explanation,
}) {
  return UnifiedResult(
    domain: RecognitionDomain.text,
    label: 'Transcribed text',
    payload: {
      'transcription': transcription,
      'detected_languages': const ['English'],
      'explanation': ?explanation,
    },
    confidence: 1,
    dataSource: SourceAttribution(
      sourceName: 'On-device OCR',
      sourceType: 'on_device_ocr',
    ),
  );
}

void main() {
  testWidgets(
    'Explain tab triggers ExplanationService, shows loading, and caches result',
    (tester) async {
      final completer = Completer<ExplanationResult>();
      final fakeService = _FakeExplanationService(
        onExplain: (_) => completer.future,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            explanationServiceProvider.overrideWithValue(fakeService),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TextResultCard(result: _buildTextResult()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(fakeService.calls, isEmpty);

      await tester.tap(find.text('Explain'));
      await tester.pump();

      expect(find.byKey(const Key('text-explain-loading')), findsOneWidget);
      expect(find.text('Generating explanation...'), findsOneWidget);
      expect(fakeService.calls, ['Water supply maintenance on Saturday.']);

      completer.complete(
        const ExplanationResult(
          explanation: 'The water will be turned off on Saturday for repairs.',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('text-explain-loading')), findsNothing);
      expect(
        find.text('The water will be turned off on Saturday for repairs.'),
        findsOneWidget,
      );

      // Switching away and back uses the cached explanation without re-calling.
      await tester.tap(find.text('Transcript'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explain'));
      await tester.pumpAndSettle();

      expect(fakeService.calls, hasLength(1));
      expect(
        find.text('The water will be turned off on Saturday for repairs.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Explain tab shows retryable error and recovers on retry', (
    tester,
  ) async {
    var attempt = 0;
    final fakeService = _FakeExplanationService(
      onExplain: (_) async {
        attempt++;
        if (attempt == 1) {
          throw const GeminiApiException(
            message: 'Upstream error',
            statusCode: 503,
          );
        }
        return const ExplanationResult(
          explanation: 'Recovered plain-language explanation.',
        );
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [explanationServiceProvider.overrideWithValue(fakeService)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextResultCard(result: _buildTextResult()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('text-explain-error')), findsOneWidget);
    expect(
      find.text(
        'The explanation service is temporarily unavailable. Please try again.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('text-explain-retry-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('text-explain-retry-button')));
    await tester.pumpAndSettle();

    expect(fakeService.calls, hasLength(2));
    expect(find.byKey(const Key('text-explain-error')), findsNothing);
    expect(find.text('Recovered plain-language explanation.'), findsOneWidget);
  });

  testWidgets('Explain tab shows empty state when transcription is empty', (
    tester,
  ) async {
    final fakeService = _FakeExplanationService(
      onExplain: (_) async =>
          const ExplanationResult(explanation: 'Should not be called'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [explanationServiceProvider.overrideWithValue(fakeService)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextResultCard(
                result: _buildTextResult(transcription: '   '),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('text-explain-empty')), findsOneWidget);
    expect(find.text('No text available to explain.'), findsOneWidget);
    expect(fakeService.calls, isEmpty);
  });

  testWidgets('Explain tab uses pre-populated explanation without API call', (
    tester,
  ) async {
    final fakeService = _FakeExplanationService(
      onExplain: (_) async =>
          const ExplanationResult(explanation: 'Should not be called'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [explanationServiceProvider.overrideWithValue(fakeService)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextResultCard(
                result: _buildTextResult(
                  explanation: 'Precomputed explanation',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();

    expect(find.text('Precomputed explanation'), findsOneWidget);
    expect(fakeService.calls, isEmpty);
  });

  testWidgets('Explain tab treats empty API response as retryable error', (
    tester,
  ) async {
    final fakeService = _FakeExplanationService(
      onExplain: (_) async => const ExplanationResult(explanation: '   '),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [explanationServiceProvider.overrideWithValue(fakeService)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextResultCard(result: _buildTextResult()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('text-explain-error')), findsOneWidget);
    expect(
      find.text('The explanation returned empty. Please try again.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('text-explain-retry-button')), findsOneWidget);
  });
}
