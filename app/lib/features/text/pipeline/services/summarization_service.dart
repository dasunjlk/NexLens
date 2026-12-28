import '../../../../data/remote/gemini_api_client.dart';
import '../models/summary_result.dart';
import 'text_prompt_guard.dart';

/// Requests a concise summary through the injected Gemini API client.
class SummarizationService {
  /// Creates a summarizer using the existing backend API integration.
  const SummarizationService({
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

  /// Summarizes [text] when called by the user-facing pipeline.
  Future<SummaryResult> summarize(String text) async {
    final chunks = TextPromptGuard.chunkText(text);
    if (chunks.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Must not be empty');
    }

    if (chunks.length == 1) {
      final summary = await geminiApiClient.generate(
        prompt: TextPromptGuard.buildDelimitedPrompt(
          'Summarize the following OCR document clearly and concisely.',
          chunks.first,
        ),
        systemInstruction: TextPromptGuard.summarizationSystemInstruction,
      );
      return SummaryResult(summary: summary);
    }

    final partialSummaries = <String>[];
    for (final chunk in chunks) {
      final part = await geminiApiClient.generate(
        prompt: TextPromptGuard.buildDelimitedPrompt(
          'Summarize this section of the OCR document concisely.',
          chunk,
        ),
        systemInstruction: TextPromptGuard.summarizationSystemInstruction,
      );
      partialSummaries.add(part.trim());
    }

    final combined = _boundMergedText(partialSummaries.join('\n\n'));
    final mergedSummary = await geminiApiClient.generate(
      prompt: TextPromptGuard.buildDelimitedPrompt(
        'Combine these section summaries into one clear, concise summary.',
        combined,
      ),
      systemInstruction: TextPromptGuard.summarizationSystemInstruction,
    );
    return SummaryResult(summary: mergedSummary);
  }

  String _boundMergedText(String merged) {
    if (merged.length <= TextPromptGuard.maxMergedChars) {
      return merged;
    }
    return merged.substring(0, TextPromptGuard.maxMergedChars);
  }
}
