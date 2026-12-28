import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/remote/gemini_api_client.dart';
import '../../../auth/providers/auth_provider.dart';
import '../services/explanation_service.dart';
import '../services/summarization_service.dart';
import '../services/text_pipeline.dart';

/// Provides the authenticated backend Gemini proxy client.
final geminiApiClientProvider = Provider<GeminiApiClient>((ref) {
  final backendBaseUrl = const String.fromEnvironment('BACKEND_BASE_URL');
  if (backendBaseUrl.trim().isEmpty) {
    throw StateError(
      'BACKEND_BASE_URL must be set with --dart-define for AI text features.',
    );
  }

  final client = GeminiApiClient(
    baseUri: Uri.parse(backendBaseUrl),
    accessTokenProvider: () =>
        ref.read(authProvider.notifier).getValidAccessToken(),
    tokenRefresher: () =>
        ref.read(authProvider.notifier).refreshAndGetAccessToken(),
  );
  ref.onDispose(client.close);
  return client;
});

/// Provides text summarization using the existing Gemini backend.
final summarizationServiceProvider = Provider<SummarizationService>(
  (ref) => SummarizationService(
    geminiApiClientResolver: () => ref.read(geminiApiClientProvider),
  ),
);

/// Provides text explanation using the existing Gemini backend.
final explanationServiceProvider = Provider<ExplanationService>(
  (ref) => ExplanationService(
    geminiApiClientResolver: () => ref.read(geminiApiClientProvider),
  ),
);

/// Provides the text pipeline with its OCR and AI services injected.
final textPipelineProvider = Provider<TextPipeline>((ref) {
  final pipeline = TextPipeline(
    summarizationService: ref.watch(summarizationServiceProvider),
    explanationService: ref.watch(explanationServiceProvider),
  );
  ref.onDispose(() => unawaited(pipeline.dispose()));
  return pipeline;
});
