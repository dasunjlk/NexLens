import '../../../../data/remote/gemini_api_client.dart';
import '../models/explanation_result.dart';

/// Requests a plain-language explanation through the injected Gemini client.
class ExplanationService {
  /// Creates an explainer using the existing backend API integration.
  const ExplanationService({required this.geminiApiClient});

  /// The injected backend Gemini client.
  final GeminiApiClient geminiApiClient;

  /// Explains [text] when called by the user-facing pipeline.
  Future<ExplanationResult> explain(String text) async {
    final source = text.trim();
    if (source.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Must not be empty');
    }

    final explanation = await geminiApiClient.generate(
      prompt: 'Explain this text in simple language:\n\n$source',
    );
    return ExplanationResult(explanation: explanation);
  }
}
