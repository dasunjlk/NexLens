import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/pipeline/contracts.dart';
import '../../router/uncertainty_policy.dart';
import '../data/recognition_api_client.dart';
import '../domain/recognition_state.dart';

final recognitionApiClientProvider = Provider<RecognitionApiClient>((ref) {
  return RecognitionApiClient();
});

final recognitionProvider =
    NotifierProvider<RecognitionNotifier, RecognitionState>(
      RecognitionNotifier.new,
    );

class RecognitionNotifier extends Notifier<RecognitionState> {
  @override
  RecognitionState build() {
    return const RecognitionState();
  }

  Future<void> recognizeImage(
    String imagePath, {
    RecognitionDomain? overrideDomain,
  }) async {
    state = state.copyWith(
      isRecognizing: true,
      capturedImagePath: imagePath,
      clearError: true,
    );

    try {
      final client = ref.read(recognitionApiClientProvider);
      final input = PipelineInput(imageReference: imagePath);
      final request = RecognizeRequest(
        input: input,
        overrideDomain: overrideDomain,
      );

      final response = await client.recognize(request);
      UnifiedResult? activeResult;

      if (response.action == RoutingAction.autoDispatch &&
          response.results.isNotEmpty) {
        activeResult = response.results.values.first;
      }

      state = state.copyWith(
        isRecognizing: false,
        response: response,
        activeResult: activeResult,
      );
    } catch (e) {
      state = state.copyWith(isRecognizing: false, errorMessage: e.toString());
    }
  }

  void reset() {
    state = const RecognitionState();
  }
}
