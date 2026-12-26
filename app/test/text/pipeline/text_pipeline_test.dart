import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/data/remote/gemini_api_client.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/domain/pipeline/pipeline_registry.dart';
import 'package:nexlens/features/text/ocr/models/ocr_result.dart';
import 'package:nexlens/features/text/pipeline/services/explanation_service.dart';
import 'package:nexlens/features/text/pipeline/services/summarization_service.dart';
import 'package:nexlens/features/text/pipeline/services/text_pipeline.dart';
import 'package:nexlens/features/text/pipeline/services/transcription_service.dart';
import 'package:nexlens/features/text/pipeline/utils/reading_order_sorter.dart';

void main() {
  group('ReadingOrderSorter', () {
    test('sorts blocks by row and then left-to-right', () {
      final sorter = ReadingOrderSorter();
      final blocks = ['bottom', 'right', 'left'];
      final boxes = [
        const Rect.fromLTWH(10, 50, 20, 10),
        const Rect.fromLTWH(50, 10, 20, 15),
        const Rect.fromLTWH(5, 12, 20, 15),
      ];

      expect(sorter.sortBlocks(blocks, boxes), ['left', 'right', 'bottom']);
    });

    test('preserves source order when block boxes do not align', () {
      final sorter = ReadingOrderSorter();

      expect(
        sorter.sortBlocks(
          ['first', 'second'],
          [const Rect.fromLTWH(10, 20, 10, 10)],
        ),
        ['first', 'second'],
      );
    });

    test('does not claim line-level spatial ordering', () {
      final sorter = ReadingOrderSorter();

      expect(sorter.sortLines(['second', 'first']), ['second', 'first']);
    });
  });

  test('transcribes blocks cleanly and preserves paragraph boundaries', () {
    final service = TranscriptionService();

    expect(
      service.transcribe(['  First   block\ncontinued ', 'Second\tblock']),
      'First block\ncontinued\n\nSecond block',
    );
    expect(
      service.transcribe([], fallbackLines: [' One  ', 'Two']),
      'One\nTwo',
    );
  });

  test('pipeline does not call Gemini until requested', () async {
    final prompts = <String>[];
    final httpClient = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      prompts.add(body['prompt'] as String);
      return http.Response(
        jsonEncode({'text': 'Generated answer'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final geminiClient = GeminiApiClient(
      baseUri: Uri.parse('https://backend.example'),
      accessTokenProvider: () => 'access-token',
      httpClient: httpClient,
    );
    final pipeline = TextPipeline(
      summarizationService: SummarizationService(geminiApiClient: geminiClient),
      explanationService: ExplanationService(geminiApiClient: geminiClient),
    );
    final document = pipeline.processText(
      OCRResult(
        text: 'North\nSouth',
        blocks: ['South', 'North'],
        lines: ['South', 'North'],
        regionBoxes: [
          const Rect.fromLTWH(10, 40, 30, 10),
          const Rect.fromLTWH(10, 10, 30, 10),
        ],
      ),
    );

    expect(document.transcription, 'North\n\nSouth');
    expect(document.orderedBlocks, ['North', 'South']);
    expect(prompts, isEmpty);

    final summary = await pipeline.summarize(document);
    expect(summary.summary, 'Generated answer');
    expect(prompts, hasLength(1));
    expect(prompts.single, contains('Summarize'));
    expect(prompts.single, contains('North'));

    final explanation = await pipeline.explain(document);
    expect(explanation.explanation, 'Generated answer');
    expect(prompts, hasLength(2));
    expect(prompts.last, contains('Explain this text'));
  });

  test(
    'text pipeline registers and recognizes through CommonPipeline',
    () async {
      final httpClient = MockClient((_) async {
        throw StateError('AI must not run during recognition');
      });
      final geminiClient = GeminiApiClient(
        baseUri: Uri.parse('https://backend.example'),
        accessTokenProvider: () => 'access-token',
        httpClient: httpClient,
      );
      final pipeline = TextPipeline(
        summarizationService: SummarizationService(
          geminiApiClient: geminiClient,
        ),
        explanationService: ExplanationService(geminiApiClient: geminiClient),
      );
      final registry = PipelineRegistry()..register(pipeline);

      final result = await registry.execute(
        RecognitionDomain.text,
        'text_pipeline',
        PipelineInput(
          imageReference: 'scan.jpg',
          context: ContextEnvelope(textContext: '  Read   this.\nNext line.  '),
        ),
      );

      expect(result.domain, RecognitionDomain.text);
      expect(result.label, 'Transcribed text');
      expect(result.payload['transcription'], 'Read this.\nNext line.');
      expect(result.dataSource?.sourceName, 'On-device OCR');
      expect(result.confidence, 1);
      expect(result.unresolved, isFalse);
      expect(registry.getForDomain(RecognitionDomain.text), [pipeline]);
    },
  );

  test('GeminiApiClient sends authenticated proxy requests', () async {
    late http.Request capturedRequest;
    final client = GeminiApiClient(
      baseUri: Uri.parse('https://backend.example'),
      accessTokenProvider: () => 'test-token',
      httpClient: MockClient((request) async {
        capturedRequest = request;
        return http.Response('{"text":"Generated"}', 200);
      }),
    );

    final text = await client.generate(prompt: 'A prompt');

    expect(text, 'Generated');
    expect(capturedRequest.url.path, '/v1/gemini/generate');
    expect(capturedRequest.headers['authorization'], 'Bearer test-token');
    expect(jsonDecode(capturedRequest.body), {'prompt': 'A prompt'});
  });

  test('GeminiApiClient surfaces authentication and backend errors', () async {
    final unauthenticatedClient = GeminiApiClient(
      baseUri: Uri.parse('https://backend.example'),
      accessTokenProvider: () => null,
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );
    await expectLater(
      unauthenticatedClient.generate(prompt: 'A prompt'),
      throwsA(
        isA<GeminiApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );

    final failingClient = GeminiApiClient(
      baseUri: Uri.parse('https://backend.example'),
      accessTokenProvider: () => 'test-token',
      httpClient: MockClient(
        (_) async => http.Response('{"message":"Rate limited"}', 429),
      ),
    );
    await expectLater(
      failingClient.generate(prompt: 'A prompt'),
      throwsA(
        isA<GeminiApiException>()
            .having((error) => error.statusCode, 'statusCode', 429)
            .having((error) => error.message, 'message', 'Rate limited'),
      ),
    );
  });

  test(
    'GeminiApiClient refreshes token and retries once on HTTP 401',
    () async {
      var calls = 0;
      var refreshCalls = 0;
      final client = GeminiApiClient(
        baseUri: Uri.parse('https://backend.example'),
        accessTokenProvider: () => 'expired-token',
        tokenRefresher: () async {
          refreshCalls += 1;
          return 'fresh-token';
        },
        httpClient: MockClient((request) async {
          calls += 1;
          if (calls == 1) {
            expect(request.headers['authorization'], 'Bearer expired-token');
            return http.Response('{"detail":"Token expired"}', 401);
          }
          expect(request.headers['authorization'], 'Bearer fresh-token');
          return http.Response('{"text":"Refreshed"}', 200);
        }),
      );

      final text = await client.generate(prompt: 'A prompt');
      expect(text, 'Refreshed');
      expect(calls, 2);
      expect(refreshCalls, 1);
    },
  );

  test('TextPipeline emits FR-42 handwriting warning when handwriting_detected metadata is set', () async {
    final geminiClient = GeminiApiClient(
      baseUri: Uri.parse('https://backend.example'),
      accessTokenProvider: () => 'access-token',
      httpClient: MockClient((_) async => throw StateError('unused')),
    );
    final pipeline = TextPipeline(
      summarizationService: SummarizationService(geminiApiClient: geminiClient),
      explanationService: ExplanationService(geminiApiClient: geminiClient),
    );

    final result = await pipeline.recognize(
      PipelineInput(
        imageReference: 'notes.jpg',
        context: ContextEnvelope(
          textContext: 'Handwritten note',
          metadata: const {'handwriting_detected': true},
        ),
      ),
    );

    expect(result.domain, RecognitionDomain.text);
    expect(
      result.warnings,
      contains(TextPipeline.handwritingUnsupportedWarning),
    );
  });

  test('TextPipeline emits FR-42 handwriting warning when handwriting_detected metadata is set', () async {
    final geminiClient = GeminiApiClient(
      baseUri: Uri.parse('https://backend.example'),
      accessTokenProvider: () => 'access-token',
      httpClient: MockClient((_) async => throw StateError('unused')),
    );
    final pipeline = TextPipeline(
      summarizationService: SummarizationService(geminiApiClient: geminiClient),
      explanationService: ExplanationService(geminiApiClient: geminiClient),
    );

    final result = await pipeline.recognize(
      PipelineInput(
        imageReference: 'notes.jpg',
        context: ContextEnvelope(
          textContext: 'Handwritten note',
          metadata: const {'handwriting_detected': true},
        ),
      ),
    );

    expect(result.domain, RecognitionDomain.text);
    expect(
      result.warnings,
      contains(TextPipeline.handwritingUnsupportedWarning),
    );
  });
}
