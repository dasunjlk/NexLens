import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/data/remote/gemini_api_client.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/result/presentation/widgets/text_result_card.dart';
import 'package:nexlens/features/text/pipeline/models/summary_result.dart';
import 'package:nexlens/features/text/pipeline/providers/text_pipeline_providers.dart';
import 'package:nexlens/features/text/pipeline/services/summarization_service.dart';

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

UnifiedResult _liveTextResult({
  String? transcription = 'Printed notice about scheduled water maintenance.',
  String? summary,
}) {
  return UnifiedResult(
    domain: RecognitionDomain.text,
    label: 'Transcribed text',
    payload: {
      'transcription': ?transcription,
      'summary': ?summary,
      'detected_languages': const ['English'],
    },
    confidence: 1,
    dataSource: SourceAttribution(
      sourceName: 'On-device OCR',
      sourceType: 'on_device_ocr',
    ),
  );
}

Widget _wrapWithProviders({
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
    'Summary tab requests SummarizationService once, shows loading, and caches result',
    (tester) async {
      final completer = Completer<SummaryResult>();
      final fakeService = _FakeSummarizationService(
        onSummarize: (_) => completer.future,
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          summarizationService: fakeService,
          child: TextResultCard(result: _liveTextResult()),
        ),
      );

      expect(fakeService.callCount, 0);

      // Tap Summary tab: shows loading and triggers one request.
      await tester.tap(find.text('Summary'));
      await tester.pump();

      expect(fakeService.callCount, 1);
      expect(
        fakeService.receivedInputs.single,
        'Printed notice about scheduled water maintenance.',
      );
      expect(find.byKey(const Key('text-summary-loading')), findsOneWidget);
      expect(find.text('Generating summary...'), findsOneWidget);

      // Complete the request and verify summary renders.
      completer.complete(
        const SummaryResult(summary: 'Water maintenance is scheduled.'),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('text-summary-loading')), findsNothing);
      expect(find.text('Water maintenance is scheduled.'), findsOneWidget);

      // Switch to Transcript and back to Summary: cached, no second call.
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
      _wrapWithProviders(
        summarizationService: fakeService,
        child: TextResultCard(result: _liveTextResult()),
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

    // Retry succeeds and caches the summary.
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
        _wrapWithProviders(
          summarizationService: fakeService,
          child: TextResultCard(result: _liveTextResult(transcription: null)),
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
        _wrapWithProviders(
          summarizationService: fakeService,
          child: TextResultCard(
            result: _liveTextResult(summary: 'Precomputed summary'),
          ),
        ),
      );

      await tester.tap(find.text('Summary'));
      await tester.pumpAndSettle();

      expect(fakeService.callCount, 0);
      expect(find.text('Precomputed summary'), findsOneWidget);
    },
  );
}
