import '../../../domain/pipeline/contracts.dart';
import '../../router/uncertainty_policy.dart';
import '../data/recognition_api_client.dart';

class RecognitionState {
  final bool isRecognizing;
  final String? capturedImagePath;
  final RecognizeResponse? response;
  final UnifiedResult? activeResult;
  final String? errorMessage;

  const RecognitionState({
    this.isRecognizing = false,
    this.capturedImagePath,
    this.response,
    this.activeResult,
    this.errorMessage,
  });

  bool get isUnresolved =>
      response?.action == RoutingAction.askUser ||
      (activeResult != null && activeResult!.unresolved);

  RecognitionState copyWith({
    bool? isRecognizing,
    String? capturedImagePath,
    RecognizeResponse? response,
    UnifiedResult? activeResult,
    String? errorMessage,
    bool clearError = false,
    bool clearResponse = false,
    bool clearActiveResult = false,
  }) {
    return RecognitionState(
      isRecognizing: isRecognizing ?? this.isRecognizing,
      capturedImagePath: capturedImagePath ?? this.capturedImagePath,
      response: clearResponse ? null : response ?? this.response,
      activeResult: clearActiveResult
          ? null
          : activeResult ?? this.activeResult,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
