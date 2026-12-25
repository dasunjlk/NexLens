import '../../../domain/pipeline/contracts.dart';
import '../../router/uncertainty_policy.dart';
import '../data/recognition_api_client.dart';

class RecognitionState {
  final bool isRecognizing;
  final String? capturedImagePath;
  final String? detectedTextPreview;
  final RecognizeResponse? response;
  final UnifiedResult? activeResult;
  final String? errorMessage;
  final String? persistenceWarning;
  final List<RoutingDecisionLog> routingLogs;

  const RecognitionState({
    this.isRecognizing = false,
    this.capturedImagePath,
    this.detectedTextPreview,
    this.response,
    this.activeResult,
    this.errorMessage,
    this.persistenceWarning,
    this.routingLogs = const [],
  });

  bool get isUnresolved =>
      response?.action == RoutingAction.askUser ||
      (activeResult != null && activeResult!.unresolved);

  RoutingDecisionLog? get lastRoutingLog =>
      routingLogs.isEmpty ? null : routingLogs.last;

  RecognitionState copyWith({
    bool? isRecognizing,
    String? capturedImagePath,
    String? detectedTextPreview,
    RecognizeResponse? response,
    UnifiedResult? activeResult,
    String? errorMessage,
    String? persistenceWarning,
    List<RoutingDecisionLog>? routingLogs,
    bool clearError = false,
    bool clearPersistenceWarning = false,
    bool clearResponse = false,
    bool clearActiveResult = false,
    bool clearDetectedText = false,
  }) {
    return RecognitionState(
      isRecognizing: isRecognizing ?? this.isRecognizing,
      capturedImagePath: capturedImagePath ?? this.capturedImagePath,
      detectedTextPreview: clearDetectedText
          ? null
          : detectedTextPreview ?? this.detectedTextPreview,
      response: clearResponse ? null : response ?? this.response,
      activeResult: clearActiveResult
          ? null
          : activeResult ?? this.activeResult,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      persistenceWarning: clearPersistenceWarning
          ? null
          : persistenceWarning ?? this.persistenceWarning,
      routingLogs: routingLogs ?? this.routingLogs,
    );
  }
}
