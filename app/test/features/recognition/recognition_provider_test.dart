import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/domain/pipeline/pipeline.dart';
import 'package:nexlens/features/history/providers/history_provider.dart';
import 'package:nexlens/features/product/barcode/models/barcode_results.dart';
import 'package:nexlens/features/product/barcode/services/barcode_decoder_service.dart';
import 'package:nexlens/features/product/lookup/interfaces/lookup_provider.dart';
import 'package:nexlens/features/product/lookup/models/lookup_outcome.dart';
import 'package:nexlens/features/product/lookup/services/lookup_pipeline.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/recognition/providers/recognition_provider.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';
import 'package:nexlens/features/text/ocr/models/ocr_result.dart';
import 'package:nexlens/features/text/ocr/services/on_device_ocr_service.dart';
import 'package:nexlens/features/text/pipeline/models/explanation_result.dart';
import 'package:nexlens/features/text/pipeline/models/summary_result.dart';
import 'package:nexlens/features/text/pipeline/models/text_document.dart';
import 'package:nexlens/features/text/pipeline/services/explanation_service.dart';
import 'package:nexlens/features/text/pipeline/services/summarization_service.dart';
import 'package:nexlens/features/text/pipeline/services/text_pipeline.dart';

void main() {
  test(
    'recognizeImage sends on-device perception and image metadata',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3, 4]);

      final mockClient = _MockRecognitionApiClient();
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder([
              BarcodeResult(
                value: '4006381333931',
                format: 'ean13',
                isValid: true,
              ),
            ]),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(
              OCRResult(text: '2x + 3 = 11', blocks: ['2x + 3 = 11']),
            ),
          ),
        ],
      );

      try {
        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(imageFile.path);

        final state = container.read(recognitionProvider);
        final request = mockClient.requests.single;
        expect(state.isRecognizing, isFalse);
        expect(state.capturedImagePath, imageFile.path);
        expect(state.activeResult?.domain, RecognitionDomain.equation);
        expect(
          request.strategyId,
          RouterStrategy.deterministicPrefilter.wireValue,
        );
        expect(request.input.context.textContext, '2x + 3 = 11');
        expect(
          request.input.context.metadata.containsKey('image_mime_type'),
          isFalse,
        );
        expect(
          request.input.context.metadata.containsKey('image_base64'),
          isFalse,
        );
        final ocrMeta = request.input.context.metadata['ocr'] as Map;
        expect(ocrMeta['text'], '2x + 3 = 11');
        expect(ocrMeta['blocks'], ['2x + 3 = 11']);
        expect(ocrMeta['region_boxes'], isEmpty);
        expect(ocrMeta['block_boxes'], anyOf(isNull, isEmpty));
        expect(ocrMeta['detected_languages'], anyOf(isNull, isEmpty));
        expect(request.input.context.metadata['barcodes'], [
          {
            'value': '4006381333931',
            'format': 'ean13',
            'is_valid': true,
            'barcode_category': 'retail',
          },
        ]);
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test(
    'recognizeImage retries with vision classifier when prefilter is empty',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.png').create();
      await imageFile.writeAsBytes([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        1,
        2,
        3,
      ]);
      final mockClient = _MockRecognitionApiClient(
        responses: [
          RecognizeResponse(
            action: RoutingAction.generalDescriptionOnly,
            routerOutput: RouterOutput(
              candidates: const [],
              threshold: 0.5,
              unresolved: true,
            ),
          ),
          _equationResponse(),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder(const []),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(OCRResult.empty()),
          ),
        ],
      );

      try {
        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(imageFile.path);

        final state = container.read(recognitionProvider);
        expect(state.isRecognizing, isFalse);
        expect(state.errorMessage, isNull);
        expect(state.activeResult?.domain, RecognitionDomain.equation);
        expect(mockClient.requests, hasLength(2));
        expect(
          mockClient.requests[0].strategyId,
          RouterStrategy.deterministicPrefilter.wireValue,
        );
        expect(
          mockClient.requests[0].input.context.metadata.containsKey(
            'image_base64',
          ),
          isFalse,
        );
        expect(
          mockClient.requests[1].strategyId,
          RouterStrategy.visionClassifier.wireValue,
        );
        expect(
          mockClient.requests[1].input.context.metadata['image_base64'],
          isNotEmpty,
        );
        expect(
          mockClient.requests[1].input.context.metadata['image_mime_type'],
          'image/png',
        );
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('recognizeImage exposes API and pipeline failures', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);
    final mockClient = _MockRecognitionApiClient(
      responses: [
        RecognizeResponse(
          action: RoutingAction.autoDispatch,
          routerOutput: RouterOutput(
            candidates: [
              RouterCandidate(
                domain: RecognitionDomain.equation,
                confidence: 0.85,
              ),
            ],
            threshold: 0.5,
          ),
          errors: const {
            'equation': 'No pipeline registered for domain equation',
          },
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        recognitionApiClientProvider.overrideWithValue(mockClient),
        recognitionBarcodeDecoderProvider.overrideWithValue(
          _FakeBarcodeDecoder(const []),
        ),
        recognitionOcrServiceProvider.overrideWithValue(
          _FakeOcrService(OCRResult.empty()),
        ),
      ],
    );

    try {
      await container
          .read(recognitionProvider.notifier)
          .recognizeImage(imageFile.path);

      final state = container.read(recognitionProvider);
      expect(state.isRecognizing, isFalse);
      expect(state.errorMessage, contains('No pipeline registered'));
      expect(state.activeResult, isNull);
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'recognizeImage does not activate an unresolved pipeline result',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3]);
      final mockClient = _MockRecognitionApiClient(
        responses: [
          RecognizeResponse(
            action: RoutingAction.autoDispatch,
            routerOutput: RouterOutput(
              candidates: [
                RouterCandidate(
                  domain: RecognitionDomain.equation,
                  confidence: 0.8,
                ),
              ],
              threshold: 0.5,
            ),
            results: {
              'equation': UnifiedResult(
                label: 'Unresolved equation',
                confidence: 0,
                unresolved: true,
                warnings: const ['No expression found.'],
              ),
            },
          ),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder(const []),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(OCRResult.empty()),
          ),
        ],
      );

      try {
        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(imageFile.path);

        final state = container.read(recognitionProvider);
        expect(state.isRecognizing, isFalse);
        expect(state.activeResult, isNull);
        expect(state.errorMessage, contains('No expression found'));
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test(
    'recognizeImage exposes API exceptions and clears stale results',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3]);
      final mockClient = _MockRecognitionApiClient(
        error: RecognitionApiException('Recognition request timed out.'),
      );
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder(const []),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(OCRResult.empty()),
          ),
        ],
      );

      try {
        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(imageFile.path);

        final state = container.read(recognitionProvider);
        expect(state.isRecognizing, isFalse);
        expect(state.errorMessage, contains('Recognition request timed out'));
        expect(state.activeResult, isNull);
        expect(state.response, isNull);
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );
  test(
    'recognizeImage dispatches text locally when backend has no text pipeline',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3]);
      final mockClient = _MockRecognitionApiClient(
        responses: [
          RecognizeResponse(
            action: RoutingAction.autoDispatch,
            routerOutput: RouterOutput(
              candidates: [
                RouterCandidate(
                  domain: RecognitionDomain.text,
                  confidence: 0.9,
                ),
              ],
              selectedDomains: const [RecognitionDomain.text],
              threshold: 0.5,
            ),
            errors: const {'text': "No pipeline registered for domain 'text'"},
          ),
        ],
      );
      final fakeTextPipeline = _FakeTextPipeline(
        UnifiedResult(
          domain: RecognitionDomain.text,
          label: 'Transcribed text',
          payload: const {'transcription': 'Hello NexLens'},
          confidence: 1.0,
          dataSource: SourceAttribution(
            sourceName: 'On-device OCR',
            sourceType: 'on_device_ocr',
          ),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder(const []),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(
              OCRResult(text: 'Hello NexLens', blocks: ['Hello NexLens']),
            ),
          ),
          recognitionTextPipelineProvider.overrideWithValue(fakeTextPipeline),
        ],
      );

      try {
        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(imageFile.path);

        final state = container.read(recognitionProvider);
        expect(state.errorMessage, isNull);
        expect(state.activeResult?.domain, RecognitionDomain.text);
        expect(state.activeResult?.payload['transcription'], 'Hello NexLens');
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('recognizeImage dispatches packagedProduct locally when backend has no product pipeline', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);
    final mockClient = _MockRecognitionApiClient(
      responses: [
        RecognizeResponse(
          action: RoutingAction.autoDispatch,
          routerOutput: RouterOutput(
            candidates: [
              RouterCandidate(
                domain: RecognitionDomain.packagedProduct,
                confidence: 0.95,
              ),
            ],
            selectedDomains: const [RecognitionDomain.packagedProduct],
            threshold: 0.5,
          ),
          errors: const {
            'packaged_product':
                "No pipeline registered for domain 'packaged_product'",
          },
        ),
      ],
    );
    final fakeLookupPipeline = _FakeLookupPipeline(
      UnifiedResult(
        domain: RecognitionDomain.packagedProduct,
        entity: '4006381333931',
        label: 'Oat Biscuits',
        payload: const {
          'lookup_type': 'product',
          'barcode': '4006381333931',
          'name': 'Oat Biscuits',
        },
        confidence: 0.95,
        dataSource: SourceAttribution(
          sourceName: 'Open Food Facts',
          sourceType: 'database',
        ),
      ),
    );
    final container = ProviderContainer(
      overrides: [
        recognitionApiClientProvider.overrideWithValue(mockClient),
        recognitionBarcodeDecoderProvider.overrideWithValue(
          _FakeBarcodeDecoder([
            BarcodeResult(
              value: '4006381333931',
              format: 'ean13',
              isValid: true,
            ),
          ]),
        ),
        recognitionOcrServiceProvider.overrideWithValue(
          _FakeOcrService(OCRResult.empty()),
        ),
        recognitionLookupPipelineProvider.overrideWith(
          (ref) async => fakeLookupPipeline,
        ),
      ],
    );

    try {
      await container
          .read(recognitionProvider.notifier)
          .recognizeImage(imageFile.path);

      final state = container.read(recognitionProvider);
      expect(state.errorMessage, isNull);
      expect(state.activeResult?.domain, RecognitionDomain.packagedProduct);
      expect(state.activeResult?.payload['name'], 'Oat Biscuits');
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });

  test('recognizeImage records routingLogs and detectedTextPreview across override', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);
    final mockClient = _MockRecognitionApiClient(
      responses: [
        RecognizeResponse(
          action: RoutingAction.askUser,
          routerOutput: RouterOutput(
            strategy: RouterStrategy.visionClassifier,
            candidates: [
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.42),
            ],
            threshold: 0.5,
            unresolved: true,
            latencyMs: 120.0,
          ),
          promptCandidates: [
            RouterCandidate(domain: RecognitionDomain.text, confidence: 0.42),
          ],
        ),
        RecognizeResponse(
          action: RoutingAction.autoDispatch,
          routerOutput: RouterOutput(
            strategy: RouterStrategy.manualOverride,
            candidates: [
              RouterCandidate(
                domain: RecognitionDomain.equation,
                confidence: 1.0,
              ),
            ],
            selectedDomains: const [RecognitionDomain.equation],
            threshold: 0.5,
            unresolved: false,
          ),
          results: {
            'equation': UnifiedResult(
              domain: RecognitionDomain.equation,
              confidence: 0.9,
              dataSource: SourceAttribution(
                sourceName: 'SymPy',
                sourceType: 'solver',
              ),
            ),
          },
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        recognitionApiClientProvider.overrideWithValue(mockClient),
        recognitionBarcodeDecoderProvider.overrideWithValue(
          _FakeBarcodeDecoder(const []),
        ),
        recognitionOcrServiceProvider.overrideWithValue(
          _FakeOcrService(OCRResult(text: 'x + 1 = 2', blocks: ['x + 1 = 2'])),
        ),
      ],
    );

    try {
      final notifier = container.read(recognitionProvider.notifier);
      await notifier.recognizeImage(imageFile.path);
      var state = container.read(recognitionProvider);
      expect(state.detectedTextPreview, 'x + 1 = 2');
      expect(state.routingLogs, hasLength(1));
      expect(state.lastRoutingLog?.action, RoutingAction.askUser);
      expect(state.lastRoutingLog?.overridden, isFalse);

      await notifier.recognizeImage(
        imageFile.path,
        overrideDomain: RecognitionDomain.equation,
      );
      state = container.read(recognitionProvider);
      expect(state.routingLogs, hasLength(2));
      expect(state.lastRoutingLog?.action, RoutingAction.autoDispatch);
      expect(state.lastRoutingLog?.overridden, isTrue);
      expect(state.lastRoutingLog?.selectedDomains, [
        RecognitionDomain.equation,
      ]);
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });

  test('recognizeImage records routingLogs and detectedTextPreview across override', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);
    final mockClient = _MockRecognitionApiClient(
      responses: [
        RecognizeResponse(
          action: RoutingAction.askUser,
          routerOutput: RouterOutput(
            strategy: RouterStrategy.visionClassifier,
            candidates: [
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.42),
            ],
            threshold: 0.5,
            unresolved: true,
            latencyMs: 120.0,
          ),
          promptCandidates: [
            RouterCandidate(domain: RecognitionDomain.text, confidence: 0.42),
          ],
        ),
        RecognizeResponse(
          action: RoutingAction.autoDispatch,
          routerOutput: RouterOutput(
            strategy: RouterStrategy.manualOverride,
            candidates: [
              RouterCandidate(
                domain: RecognitionDomain.equation,
                confidence: 1.0,
              ),
            ],
            selectedDomains: const [RecognitionDomain.equation],
            threshold: 0.5,
            unresolved: false,
          ),
          results: {
            'equation': UnifiedResult(
              domain: RecognitionDomain.equation,
              confidence: 0.9,
              dataSource: SourceAttribution(
                sourceName: 'SymPy',
                sourceType: 'solver',
              ),
            ),
          },
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        recognitionApiClientProvider.overrideWithValue(mockClient),
        recognitionBarcodeDecoderProvider.overrideWithValue(
          _FakeBarcodeDecoder(const []),
        ),
        recognitionOcrServiceProvider.overrideWithValue(
          _FakeOcrService(OCRResult(text: 'x + 1 = 2', blocks: ['x + 1 = 2'])),
        ),
      ],
    );

    try {
      final notifier = container.read(recognitionProvider.notifier);
      await notifier.recognizeImage(imageFile.path);
      var state = container.read(recognitionProvider);
      expect(state.detectedTextPreview, 'x + 1 = 2');
      expect(state.routingLogs, hasLength(1));
      expect(state.lastRoutingLog?.action, RoutingAction.askUser);
      expect(state.lastRoutingLog?.overridden, isFalse);

      await notifier.recognizeImage(
        imageFile.path,
        overrideDomain: RecognitionDomain.equation,
      );
      state = container.read(recognitionProvider);
      expect(state.routingLogs, hasLength(2));
      expect(state.lastRoutingLog?.action, RoutingAction.autoDispatch);
      expect(state.lastRoutingLog?.overridden, isTrue);
      expect(state.lastRoutingLog?.selectedDomains, [
        RecognitionDomain.equation,
      ]);
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });

  test('recognizeImage maps RecognitionApiException and unexpected errors to friendly messages', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);
    final mockClient = _MockRecognitionApiClient(
      error: RecognitionApiException(
        'Rate limit exceeded. Please try again later.',
        statusCode: 429,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        recognitionApiClientProvider.overrideWithValue(mockClient),
        recognitionBarcodeDecoderProvider.overrideWithValue(
          _FakeBarcodeDecoder(const []),
        ),
        recognitionOcrServiceProvider.overrideWithValue(
          _FakeOcrService(OCRResult.empty()),
        ),
      ],
    );

    try {
      await container
          .read(recognitionProvider.notifier)
          .recognizeImage(imageFile.path);

      final state = container.read(recognitionProvider);
      expect(state.errorMessage, isNotNull);
      expect(state.errorMessage, isNot(contains('RecognitionApiException')));
      expect(state.errorMessage, isNot(contains('status:')));
      expect(
        state.errorMessage,
        equals('Too many requests. Please wait a moment and try again.'),
      );
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });

  test('recognizeImage sets persistenceWarning when saving history fails without discarding result', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);
    final mockClient = _MockRecognitionApiClient();
    final container = ProviderContainer(
      overrides: [
        recognitionApiClientProvider.overrideWithValue(mockClient),
        recognitionBarcodeDecoderProvider.overrideWithValue(
          _FakeBarcodeDecoder(const []),
        ),
        recognitionOcrServiceProvider.overrideWithValue(
          _FakeOcrService(OCRResult.empty()),
        ),
        historyRepositoryProvider.overrideWith(
          (ref) async => throw StateError('DB unavailable'),
        ),
      ],
    );

    try {
      await container
          .read(recognitionProvider.notifier)
          .recognizeImage(imageFile.path);

      final state = container.read(recognitionProvider);
      expect(state.errorMessage, isNull);
      expect(state.activeResult?.domain, RecognitionDomain.equation);
      expect(
        state.persistenceWarning,
        equals('Result could not be saved to history.'),
      );
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'recognizeImage ignores concurrent calls while recognition is in progress',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3]);
      final completer = Completer<RecognizeResponse>();
      final mockClient = _CompleterRecognitionApiClient(completer);
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder(const []),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(OCRResult.empty()),
          ),
        ],
      );

      try {
        final notifier = container.read(recognitionProvider.notifier);
        final first = notifier.recognizeImage(imageFile.path);
        final second = notifier.recognizeImage(imageFile.path);

        expect(container.read(recognitionProvider).isRecognizing, isTrue);
        completer.complete(_equationResponse());
        await Future.wait([first, second]);

        final state = container.read(recognitionProvider);
        expect(state.isRecognizing, isFalse);
        expect(state.activeResult?.domain, RecognitionDomain.equation);
        expect(mockClient.requests, hasLength(1));
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test(
    'cancelRecognition clears isRecognizing and ignores stale response',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3]);
      final completer = Completer<RecognizeResponse>();
      final mockClient = _CompleterRecognitionApiClient(completer);
      final container = ProviderContainer(
        overrides: [
          recognitionApiClientProvider.overrideWithValue(mockClient),
          recognitionBarcodeDecoderProvider.overrideWithValue(
            _FakeBarcodeDecoder(const []),
          ),
          recognitionOcrServiceProvider.overrideWithValue(
            _FakeOcrService(OCRResult.empty()),
          ),
        ],
      );

      try {
        final notifier = container.read(recognitionProvider.notifier);
        final inFlight = notifier.recognizeImage(imageFile.path);
        await Future<void>.delayed(Duration.zero);

        notifier.cancelRecognition();
        expect(container.read(recognitionProvider).isRecognizing, isFalse);

        completer.complete(_equationResponse());
        await inFlight;

        final state = container.read(recognitionProvider);
        expect(state.isRecognizing, isFalse);
        expect(state.activeResult, isNull);
        expect(state.response, isNull);
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('recognitionTextPipelineProvider succeeds for on-device OCR without BACKEND_BASE_URL', () async {
    final container = ProviderContainer();
    try {
      final pipeline = container.read(recognitionTextPipelineProvider);
      final result = await pipeline.recognize(
        PipelineInput(
          imageReference: 'scan.jpg',
          context: ContextEnvelope(textContext: 'On-device text'),
        ),
      );

      expect(result.domain, RecognitionDomain.text);
      expect(result.unresolved, isFalse);
      expect(result.payload['transcription'], 'On-device text');

      await expectLater(
        () => pipeline.summarize(
          TextDocument(
            transcription: 'On-device text',
            orderedBlocks: const ['On-device text'],
          ),
        ),
        throwsA(
          predicate<Object>(
            (error) => error.toString().contains('BACKEND_BASE_URL'),
          ),
        ),
      );
    } finally {
      container.dispose();
    }
  });
}

class _CompleterRecognitionApiClient extends RecognitionApiClient {
  _CompleterRecognitionApiClient(this.completer)
    : super(baseUrl: 'http://example.test');

  final Completer<RecognizeResponse> completer;
  final List<RecognizeRequest> requests = [];

  @override
  Future<RecognizeResponse> recognize(
    RecognizeRequest request, {
    String? authToken,
  }) {
    requests.add(request);
    return completer.future;
  }
}

class _MockRecognitionApiClient extends RecognitionApiClient {
  _MockRecognitionApiClient({this.error, List<RecognizeResponse>? responses})
    : _responses = [...?responses],
      super(baseUrl: 'http://example.test');

  final RecognitionApiException? error;
  final List<RecognizeResponse> _responses;
  final List<RecognizeRequest> requests = [];

  @override
  Future<RecognizeResponse> recognize(
    RecognizeRequest request, {
    String? authToken,
  }) async {
    requests.add(request);
    if (error != null) throw error!;
    if (_responses.isNotEmpty) return _responses.removeAt(0);
    return _equationResponse();
  }
}

RecognizeResponse _equationResponse() => RecognizeResponse(
  action: RoutingAction.autoDispatch,
  routerOutput: RouterOutput(
    candidates: [
      RouterCandidate(domain: RecognitionDomain.equation, confidence: 0.95),
    ],
    selectedDomains: const [RecognitionDomain.equation],
    threshold: 0.5,
  ),
  results: {
    'equation': UnifiedResult(
      domain: RecognitionDomain.equation,
      confidence: 0.95,
      dataSource: SourceAttribution(sourceName: 'SymPy', sourceType: 'solver'),
      payload: const {'solution': 'x = 5'},
    ),
  },
);

class _FakeBarcodeDecoder implements BarcodeDecoderService {
  _FakeBarcodeDecoder(this.results);

  final List<BarcodeResult> results;

  @override
  BarcodeScanner get scanner => throw UnimplementedError();

  @override
  Future<List<BarcodeResult>> decode(InputImage image) async => results;

  @override
  Future<void> dispose() async {}
}

class _FakeOcrService implements OnDeviceOCRService {
  _FakeOcrService(this.result);

  final OCRResult result;

  @override
  Future<OCRResult> recognizeText(String imagePath) async => result;

  @override
  Future<void> dispose() async {}
}

class _FakeTextPipeline implements TextPipeline {
  _FakeTextPipeline(this.result);

  final UnifiedResult result;

  @override
  PipelineMetadata get metadata => PipelineMetadata(
    pipelineId: 'fake_text',
    supportedDomains: const [RecognitionDomain.text],
    version: '0.1.0',
  );

  @override
  Future<UnifiedResult> recognize(PipelineInput input) async => result;

  @override
  Future<void> dispose() async {}

  @override
  ExplanationService get explanationService => throw UnimplementedError();

  @override
  SummarizationService get summarizationService => throw UnimplementedError();

  @override
  TextDocument processText(OCRResult result) => throw UnimplementedError();

  @override
  Future<SummaryResult> summarize(TextDocument document) =>
      throw UnimplementedError();

  @override
  Future<ExplanationResult> explain(TextDocument document) =>
      throw UnimplementedError();
}

class _FakeLookupPipeline implements LookupPipeline {
  _FakeLookupPipeline(this.result);

  final UnifiedResult result;

  @override
  PipelineMetadata get metadata => PipelineMetadata(
    pipelineId: 'fake_lookup',
    supportedDomains: const [RecognitionDomain.packagedProduct],
    version: '0.1.0',
  );

  @override
  Future<UnifiedResult> recognize(PipelineInput input) async => result;

  @override
  BarcodeDecoderService? get barcodeDecoder => null;

  @override
  LookupProvider get productProvider => throw UnimplementedError();

  @override
  LookupProvider get publicationProvider => throw UnimplementedError();

  @override
  bool isIsbnBarcode(String barcode) => false;

  @override
  Future<LookupOutcome> lookup(String barcode) => throw UnimplementedError();

  @override
  Future<LookupOutcome> lookupBarcode(String barcode) =>
      throw UnimplementedError();
}
