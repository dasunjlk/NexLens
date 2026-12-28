import '../../../../data/remote/gemini_api_client.dart';
import '../models/explanation_result.dart';
import 'text_prompt_guard.dart';

/// Requests a plain-language explanation through the injected Gemini client.
class ExplanationService {
  /// Creates an explainer using the existing backend API integration.
  const ExplanationService({
    GeminiApiClient? geminiApiClient,
    GeminiApiClient Function()? geminiApiClientResolver,
  }) : assert(
         geminiApiClient != null || geminiApiClientResolver != null,
         'Either geminiApiClient or geminiApiClientResolver must be provided.',
       ),
       _geminiApiClient = geminiApiClient,
       _geminiApiClientResolver = geminiApiClientResolver;

  final GeminiApiClient? _geminiApiClient;
  final GeminiApiClient Function()? _geminiApiClientResolver;

  /// The injected or lazily resolved backend Gemini client.
  GeminiApiClient get geminiApiClient =>
      _geminiApiClient ?? _geminiApiClientResolver!();

  /// Explains [text] when called by the user-facing pipeline.
  Future<ExplanationResult> explain(String text) async {
    final chunks = TextPromptGuard.chunkText(text);
    if (chunks.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Must not be empty');
    }

    if (chunks.length == 1) {
      final explanation = await geminiApiClient.generate(
        prompt: TextPromptGuard.buildDelimitedPrompt(
          'Explain this OCR document in simple language.',
          chunks.first,
        ),
        systemInstruction: TextPromptGuard.explanationSystemInstruction,
      );
      return ExplanationResult(explanation: explanation);
    }

    final partialExplanations = <String>[];
    for (final chunk in chunks) {
      final part = await geminiApiClient.generate(
        prompt: TextPromptGuard.buildDelimitedPrompt(
          'Explain this section of the OCR document in simple language.',
          chunk,
        ),
        systemInstruction: TextPromptGuard.explanationSystemInstruction,
      );
      partialExplanations.add(part.trim());
    }

    final combined = _boundMergedText(partialExplanations.join('\n\n'));
    final mergedExplanation = await geminiApiClient.generate(
      prompt: TextPromptGuard.buildDelimitedPrompt(
        'Combine these section explanations into one clear, simple explanation.',
        combined,
      ),
      systemInstruction: TextPromptGuard.explanationSystemInstruction,
    );
    return ExplanationResult(explanation: mergedExplanation);
  }

  String _boundMergedText(String merged) {
    if (merged.length <= TextPromptGuard.maxMergedChars) {
      return merged;
    }
    return merged.substring(0, TextPromptGuard.maxMergedChars);
  }
}
