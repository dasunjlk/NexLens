import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/recognition/domain/recognition_state.dart';
import 'package:nexlens/features/recognition/providers/recognition_provider.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';

void main() {
  test(
    'recognizeImage sends image metadata and stores the active result',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
      final imageFile = await File('${tempDir.path}/capture.jpg').create();
      await imageFile.writeAsBytes([1, 2, 3, 4]);

      final mockClient = _MockRecognitionApiClient();
      final container = ProviderContainer(
        overrides: [recognitionApiClientProvider.overrideWithValue(mockClient)],
      );

      try {
        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(imageFile.path);

        final state = container.read(recognitionProvider);
        expect(state.isRecognizing, isFalse);
        expect(state.capturedImagePath, imageFile.path);
        expect(state.activeResult?.domain, RecognitionDomain.equation);
        expect(
          mockClient.lastRequest?.input.context.metadata['image_mime_type'],
          'image/jpeg',
        );
        expect(
          mockClient.lastRequest?.input.context.metadata['image_base64'],
          isNotEmpty,
        );
      } finally {
        container.dispose();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('recognizeImage stores API errors and clears stale results', () async {
    final tempDir = await Directory.systemTemp.createTemp('nexlens-test');
    final imageFile = await File('${tempDir.path}/capture.jpg').create();
    await imageFile.writeAsBytes([1, 2, 3]);

    final mockClient = _MockRecognitionApiClient(
      error: RecognitionApiException('Recognition request timed out.'),
    );
    final container = ProviderContainer(
      overrides: [recognitionApiClientProvider.overrideWithValue(mockClient)],
    );

    try {
      await container
          .read(recognitionProvider.notifier)
          .recognizeImage(imageFile.path);

      final RecognitionState state = container.read(recognitionProvider);
      expect(state.isRecognizing, isFalse);
      expect(state.errorMessage, contains('Recognition request timed out'));
      expect(state.activeResult, isNull);
      expect(state.response, isNull);
    } finally {
      container.dispose();
      await tempDir.delete(recursive: true);
    }
  });
}

class _MockRecognitionApiClient extends RecognitionApiClient {
  _MockRecognitionApiClient({this.error})
    : super(baseUrl: 'http://example.test');

  final RecognitionApiException? error;
  RecognizeRequest? lastRequest;

  @override
  Future<RecognizeResponse> recognize(
    RecognizeRequest request, {
    String? authToken,
  }) async {
    lastRequest = request;
    if (error != null) throw error!;

    return RecognizeResponse(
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
          dataSource: SourceAttribution(
            sourceName: 'SymPy',
            sourceType: 'solver',
          ),
          payload: const {'solution': 'x = 5'},
        ),
      },
    );
  }
}
