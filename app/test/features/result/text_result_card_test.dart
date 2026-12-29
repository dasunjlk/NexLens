import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/data/remote/gemini_api_client.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/result/presentation/widgets/text_result_card.dart';
import 'package:nexlens/features/text/pipeline/models/explanation_result.dart';
import 'package:nexlens/features/text/pipeline/models/summary_result.dart';
import 'package:nexlens/features/text/pipeline/providers/text_pipeline_providers.dart';
import 'package:nexlens/features/text/pipeline/services/explanation_service.dart';
import 'package:nexlens/features/text/pipeline/services/summarization_service.dart';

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

class _FakeSummarizationService extends SummarizationService {
  _FakeSummarizationService({required this.onSummarize})
    : super(
        geminiApiClient: GeminiApiClient(
          baseUri: Uri.parse('https://example.test'),
          accessTokenProvider: () => 'test-token',
        ),
      );

  final Future<SummaryResult> Function(String text) onSummarize;
  int callCount = 0;
  final List<String> receivedInputs = [];

  @override
  Future<SummaryResult> summarize(String text) {
    callCount++;
    receivedInputs.add(text);
    return onSummarize(text);
  }
}

UnifiedResult _buildTextResult({
  String? transcription = 'Water supply maintenance on Saturday.',
  String? summary,
  String? explanation,
}) {
  return UnifiedResult(
    domain: RecognitionDomain.text,
    label: 'Transcribed text',
    payload: {
      'transcription': ?transcription,
      'summary': ?summary,
      'explanation': ?explanation,
      'detected_languages': const ['English'],
    },
    confidence: 1,
    dataSource: SourceAttribution(
      sourceName: 'On-device OCR',
      sourceType: 'on_device_ocr',
    ),
  );
}

Widget _wrapWithSummaryProvider({
  required Widget child,
  required SummarizationService summarizationService,
}) {
  return ProviderScope(
    overrides: [
      summarizationServiceProvider.overrideWithValue(summarizationService),
    ],
    child: MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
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

  testWidgets(
    'Summary tab requests SummarizationService once, shows loading, and caches result',
    (tester) async {
      final completer = Completer<SummaryResult>();
      final fakeService = _FakeSummarizationService(
        onSummarize: (_) => completer.future,
      );

      await tester.pumpWidget(
        _wrapWithSummaryProvider(
          summarizationService: fakeService,
          child: TextResultCard(
            result: _buildTextResult(
              transcription:
                  'Printed notice about scheduled water maintenance.',
            ),
          ),
        ),
      );

      expect(fakeService.callCount, 0);

      await tester.tap(find.text('Summary'));
      await tester.pump();

      expect(fakeService.callCount, 1);
      expect(
        fakeService.receivedInputs.single,
        'Printed notice about scheduled water maintenance.',
      );
      expect(find.byKey(const Key('text-summary-loading')), findsOneWidget);
      expect(find.text('Generating summary...'), findsOneWidget);

      completer.complete(
        const SummaryResult(summary: 'Water maintenance is scheduled.'),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('text-summary-loading')), findsNothing);
      expect(find.text('Water maintenance is scheduled.'), findsOneWidget);

      await tester.tap(find.text('Transcript'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();

      expect(fakeService.callCount, 1);
      expect(find.text('Water maintenance is scheduled.'), findsOneWidget);
    },
  );

  testWidgets('Summary tab shows error state and retries on failure', (
    tester,
  ) async {
    var shouldFail = true;
    final fakeService = _FakeSummarizationService(
      onSummarize: (_) async {
        if (shouldFail) {
          throw const GeminiApiException(
            message: 'Backend unavailable',
            statusCode: 503,
          );
        }
        return const SummaryResult(summary: 'Recovered summary text.');
      },
    );

    await tester.pumpWidget(
      _wrapWithSummaryProvider(
        summarizationService: fakeService,
        child: TextResultCard(result: _buildTextResult()),
      ),
    );

    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();

    expect(fakeService.callCount, 1);
    expect(find.byKey(const Key('text-summary-error')), findsOneWidget);
    expect(
      find.text(
        'The summary service is temporarily unavailable. Please try again.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('text-summary-retry-button')), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.byKey(const Key('text-summary-retry-button')));
    await tester.pumpAndSettle();

    expect(fakeService.callCount, 2);
    expect(find.byKey(const Key('text-summary-error')), findsNothing);
    expect(find.text('Recovered summary text.'), findsOneWidget);
  });

  testWidgets(
    'Summary tab shows empty state without calling service when transcription is missing',
    (tester) async {
      final fakeService = _FakeSummarizationService(
        onSummarize: (_) async => const SummaryResult(summary: 'Unused'),
      );

      await tester.pumpWidget(
        _wrapWithSummaryProvider(
          summarizationService: fakeService,
          child: TextResultCard(result: _buildTextResult(transcription: null)),
        ),
      );

      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();

      expect(fakeService.callCount, 0);
      expect(find.byKey(const Key('text-summary-empty')), findsOneWidget);
      expect(find.text('No text available to summarize.'), findsOneWidget);
    },
  );

  testWidgets(
    'Summary tab uses pre-populated payload summary without calling service',
    (tester) async {
      final fakeService = _FakeSummarizationService(
        onSummarize: (_) async => const SummaryResult(summary: 'Unused'),
      );

      await tester.pumpWidget(
        _wrapWithSummaryProvider(
          summarizationService: fakeService,
          child: TextResultCard(
            result: _buildTextResult(summary: 'Precomputed summary'),
          ),
        ),
      );

      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();

      expect(fakeService.callCount, 0);
      expect(find.text('Precomputed summary'), findsOneWidget);
    },
  );

  testWidgets(
    'renders at 360x640 without overflow, single-line tabs, and hides SP04 stubs',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: TextResultCard(result: _buildTextResult()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      for (final label in const [
        'Transcript',
        'Translation',
        'Summary',
        'Explain',
      ]) {
        final textFinder = find.text(label);
        expect(textFinder, findsOneWidget);
        final textWidget = tester.widget<Text>(textFinder);
        expect(textWidget.maxLines, 1);
        expect(textWidget.overflow, TextOverflow.ellipsis);
        expect(tester.getSize(textFinder).height, lessThan(24));
      }

      expect(find.byKey(const Key('text-language-picker')), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);
      expect(find.byKey(const Key('text-tts-player-bar')), findsNothing);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    },
  );

  testWidgets(
    'uses SelectableText for transcript, translation, summary, and explain',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TextResultCard(
                  result: UnifiedResult(
                    domain: RecognitionDomain.text,
                    label: 'Text',
                    payload: const {
                      'transcription': 'Selectable transcript',
                      'translation': 'Selectable translation',
                      'summary': 'Selectable summary',
                      'explanation': 'Selectable explanation',
                    },
                    confidence: 1,
                    dataSource: SourceAttribution(
                      sourceName: 'On-device OCR',
                      sourceType: 'on_device_ocr',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.text('Selectable transcript'), findsOneWidget);

      await tester.tap(find.text('Translation'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.text('Selectable translation'), findsOneWidget);

      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.text('Selectable summary'), findsOneWidget);

      await tester.tap(find.text('Explain'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsOneWidget);
      expect(find.text('Selectable explanation'), findsOneWidget);
    },
  );

  testWidgets(
    'copy button copies active tab text and shows snackbar feedback',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final args = methodCall.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TextResultCard(
                  result: _buildTextResult(
                    transcription: 'Water supply maintenance on Saturday.',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('text-copy-button')));
      await tester.pump();

      expect(copiedText, 'Water supply maintenance on Saturday.');
      expect(find.text('Copied to clipboard'), findsOneWidget);
    },
  );
}
