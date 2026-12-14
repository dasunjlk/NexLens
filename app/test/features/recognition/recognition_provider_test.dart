import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/product/barcode/models/barcode_results.dart';
import 'package:nexlens/features/product/barcode/services/barcode_decoder_service.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/recognition/providers/recognition_provider.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';
import 'package:nexlens/features/text/ocr/models/ocr_result.dart';
import 'package:nexlens/features/text/ocr/services/on_device_ocr_service.dart';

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
        expect(request.input.context.metadata['image_mime_type'], 'image/jpeg');
        expect(request.input.context.metadata['image_base64'], isNotEmpty);
        expect(request.input.context.metadata['ocr'], {
          'text': '2x + 3 = 11',
          'blocks': ['2x + 3 = 11'],
        });
        expect(request.input.context.metadata['barcodes'], [
          {'value': '4006381333931', 'format': 'ean13', 'is_valid': true},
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
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3]);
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
          mockClient.requests[1].strategyId,
          RouterStrategy.visionClassifier.wireValue,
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
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.85),
            ],
            threshold: 0.5,
          ),
          errors: const {'text': 'No pipeline registered for domain text'},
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
