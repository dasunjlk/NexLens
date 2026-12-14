import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/pipeline/contracts.dart';
import '../../auth/providers/auth_provider.dart';
import '../../router/uncertainty_policy.dart';
import '../data/recognition_api_client.dart';
import '../domain/recognition_state.dart';

final recognitionApiClientProvider = Provider<RecognitionApiClient>((ref) {
  final backendBaseUrl = const String.fromEnvironment('BACKEND_BASE_URL');
  if (backendBaseUrl.trim().isEmpty) {
    throw StateError(
      'BACKEND_BASE_URL must be set with --dart-define for recognition.',
    );
  }

  final client = RecognitionApiClient(
    baseUrl: backendBaseUrl,
    accessTokenProvider: () async =>
        ref.read(authProvider).session?.accessToken,
  );
  ref.onDispose(client.close);
  return client;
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
      clearResponse: true,
      clearActiveResult: true,
    );

    try {
      final imageBytes = await File(imagePath).readAsBytes();
      if (imageBytes.isEmpty) {
        throw const FormatException('Captured image is empty.');
      }

      final client = ref.read(recognitionApiClientProvider);
      final context = ContextEnvelope(
        sceneImageReference: imagePath,
        metadata: {
          'image_base64': base64Encode(imageBytes),
          'image_mime_type': 'image/jpeg',
        },
      );
      final input = PipelineInput(imageReference: imagePath, context: context);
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
