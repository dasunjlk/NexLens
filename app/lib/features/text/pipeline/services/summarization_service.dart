import '../../../../data/remote/gemini_api_client.dart';
import '../models/summary_result.dart';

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
    final source = text.trim();
    if (source.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Must not be empty');
    }

    final summary = await geminiApiClient.generate(
      prompt: 'Summarize the following text clearly and concisely:\n\n$source',
    );
    return SummaryResult(summary: summary);
  }
}
