import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../../core/errors/error_message_mapper.dart';
import '../../../data/local/database_provider.dart';
import '../../../domain/pipeline/contracts.dart';
import '../../auth/providers/auth_provider.dart';
import '../../history/providers/history_provider.dart';
import '../../product/barcode/services/barcode_decoder_service.dart';
import '../../product/lookup/clients/open_food_facts.dart';
import '../../product/lookup/clients/open_library.dart';
import '../../product/lookup/repositories/cached_lookup_repository.dart';
import '../../product/lookup/services/lookup_pipeline.dart';
import '../../router/uncertainty_policy.dart';
import '../../text/ocr/services/on_device_ocr_service.dart';
import '../../text/pipeline/providers/text_pipeline_providers.dart';
import '../../text/pipeline/services/text_pipeline.dart';
import '../data/recognition_api_client.dart';
import '../domain/recognition_state.dart';

final recognitionBarcodeDecoderProvider = Provider<BarcodeDecoderService>((
  ref,
) {
  final decoder = BarcodeDecoderService();
  ref.onDispose(() => unawaited(decoder.dispose()));
  return decoder;
});

final recognitionOcrServiceProvider = Provider<OnDeviceOCRService>((ref) {
  final service = OnDeviceOCRService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final recognitionApiClientProvider = Provider<RecognitionApiClient>((ref) {
  final backendBaseUrl = const String.fromEnvironment('BACKEND_BASE_URL');
  if (backendBaseUrl.trim().isEmpty) {
    throw StateError(
      'BACKEND_BASE_URL must be set with --dart-define for recognition.',
    );
  }

  final client = RecognitionApiClient(
    baseUrl: backendBaseUrl,
    accessTokenProvider: () =>
        ref.read(authProvider.notifier).getValidAccessToken(),
    tokenRefresher: () =>
        ref.read(authProvider.notifier).refreshAndGetAccessToken(),
  );
  ref.onDispose(client.close);
  return client;
});

final recognitionTextPipelineProvider = Provider<TextPipeline>(
  (ref) => ref.watch(textPipelineProvider),
);

final recognitionLookupPipelineProvider = FutureProvider<LookupPipeline>((
  ref,
) async {
  final database = await ref.watch(appDatabaseProvider.future);
  final openFoodFactsClient = OpenFoodFactsClient();
  ref.onDispose(openFoodFactsClient.close);
  final openLibraryClient = OpenLibraryClient();
  ref.onDispose(openLibraryClient.close);
  final repository = CachedLookupRepository(
    database: database,
    openFoodFactsClient: openFoodFactsClient,
    openLibraryClient: openLibraryClient,
  );
  return LookupPipeline(
    cachedLookupRepository: repository,
    barcodeDecoder: ref.read(recognitionBarcodeDecoderProvider),
  );
});

final recognitionProvider =
    NotifierProvider<RecognitionNotifier, RecognitionState>(
      RecognitionNotifier.new,
    );

class RecognitionNotifier extends Notifier<RecognitionState> {
  int _activeRequestId = 0;

  @override
  RecognitionState build() {
    ref.onDispose(() {
      _activeRequestId++;
    });
    return const RecognitionState();
  }

  Future<void> recognizeImage(
    String imagePath, {
    RecognitionDomain? overrideDomain,
  }) async {
    if (state.isRecognizing) {
      return;
    }

    final requestId = ++_activeRequestId;
    bool isStale() => requestId != _activeRequestId;

    state = state.copyWith(
      isRecognizing: true,
      capturedImagePath: imagePath,
      clearError: true,
      clearPersistenceWarning: true,
      clearResponse: true,
      clearActiveResult: true,
      clearDetectedText: true,
    );

    try {
      final imageBytes = await File(imagePath).readAsBytes();
      if (isStale()) {
        return;
      }
      if (imageBytes.isEmpty) {
        throw const FormatException('Captured image is empty.');
      }

      final barcodes = await ref
          .read(recognitionBarcodeDecoderProvider)
          .decode(InputImage.fromFilePath(imagePath));
      if (isStale()) {
        return;
      }
      final ocrResult = await ref
          .read(recognitionOcrServiceProvider)
          .recognizeText(imagePath);
      if (isStale()) {
        return;
      }
      final client = ref.read(recognitionApiClientProvider);
      final dynamic rawOcr = ocrResult;
      final ocrMetadata = <String, Object?>{
        'text': ocrResult.text,
        'blocks': ocrResult.blocks,
        'region_boxes': _serializeRects(_tryReadDynamic(rawOcr, 'regionBoxes')),
        'block_boxes': _serializeRects(
          _tryReadDynamic(rawOcr, 'blockBoxes') ??
              _tryReadDynamic(rawOcr, 'boundingBoxes'),
        ),
        'detected_languages': _tryReadDynamic(rawOcr, 'detectedLanguages'),
      };
      final baseMetadata = <String, dynamic>{
        'barcodes': barcodes
            .map(
              (barcode) => {
                'value': barcode.value,
                'format': barcode.format,
                'is_valid': barcode.isValid,
                'barcode_category': barcode.category.name,
                if (barcode.payloadType != null)
                  'payload_type': barcode.payloadType,
              },
            )
            .toList(growable: false),
        'ocr': ocrMetadata,
      };

      PipelineInput buildInput({required bool includeImage}) {
        final metadata = includeImage
            ? <String, dynamic>{
                ...baseMetadata,
                'image_base64': base64Encode(imageBytes),
                'image_mime_type': detectImageMimeType(imageBytes, imagePath),
              }
            : baseMetadata;
        return PipelineInput(
          imageReference: imagePath,
          context: ContextEnvelope(
            sceneImageReference: imagePath,
            textContext: ocrResult.text,
            metadata: metadata,
          ),
        );
      }

      final prefilterInput = buildInput(
        includeImage: overrideDomain == RecognitionDomain.equation,
      );
      final prefilterRequest = RecognizeRequest(
        input: prefilterInput,
        strategyId: RouterStrategy.deterministicPrefilter.wireValue,
        overrideDomain: overrideDomain,
      );

      var response = await client.recognize(prefilterRequest);
      if (isStale()) {
        return;
      }
      var activeInput = prefilterInput;
      if (overrideDomain == null &&
          response.action == RoutingAction.generalDescriptionOnly) {
        activeInput = buildInput(includeImage: true);
        response = await client.recognize(
          RecognizeRequest(
            input: activeInput,
            strategyId: RouterStrategy.visionClassifier.wireValue,
          ),
        );
        if (isStale()) {
          return;
        }
      }

      UnifiedResult? activeResult;

      if (response.action == RoutingAction.autoDispatch) {
        if (response.results.isNotEmpty) {
          final result = selectPrimaryResult(response);
          if (result.unresolved) {
            final detail = result.warnings.isEmpty
                ? result.label ??
                      'The recognition pipeline could not resolve this image.'
                : result.warnings.join(' ');
            throw RecognitionApiException(detail);
          }
          activeResult = result;
        } else {
          activeResult = await _runLocalPipeline(response, activeInput);
          if (isStale()) {
            return;
          }
          if (activeResult == null) {
            final errors = response.errors.entries
                .map((entry) => '${entry.key}: ${entry.value}')
                .join('; ');
            throw RecognitionApiException(
              errors.isEmpty
                  ? 'Recognition completed without returning a result.'
                  : 'Recognition pipeline failed: $errors',
            );
          }
        }
      }

      final decisionLog = RoutingDecisionLog(
        strategy: response.routerOutput.strategy,
        topConfidence: response.routerOutput.candidates.isEmpty
            ? null
            : response.routerOutput.candidates.first.confidence,
        threshold: response.routerOutput.threshold,
        action: response.action,
        selectedDomains: response.routerOutput.selectedDomains,
        overridden:
            overrideDomain != null ||
            response.routerOutput.strategy == RouterStrategy.manualOverride,
        latencyMs: response.routerOutput.latencyMs,
      );

      final persistenceWarning = await _persistRecognition(
        imagePath: imagePath,
        activeResult: activeResult,
        decisionLog: decisionLog,
      );
      if (isStale()) {
        return;
      }

      state = state.copyWith(
        isRecognizing: false,
        detectedTextPreview: ocrResult.text,
        response: response,
        activeResult: activeResult,
        persistenceWarning: persistenceWarning,
        routingLogs: List<RoutingDecisionLog>.unmodifiable([
          ...state.routingLogs,
          decisionLog,
        ]),
      );
    } catch (e) {
      if (isStale()) {
        return;
      }
      state = state.copyWith(
        isRecognizing: false,
        errorMessage: ErrorMessageMapper.toRecognitionMessage(e),
      );
    }
  }

  Object? _tryReadDynamic(dynamic target, String getter) {
    try {
      switch (getter) {
        case 'regionBoxes':
          return target.regionBoxes;
        case 'blockBoxes':
          return target.blockBoxes;
        case 'boundingBoxes':
          return target.boundingBoxes;
        case 'detectedLanguages':
          return target.detectedLanguages;
        default:
          return null;
      }
    } on NoSuchMethodError {
      return null;
    }
  }

  List<Map<String, double>>? _serializeRects(Object? raw) {
    if (raw is! List) {
      return null;
    }
    final rects = <Map<String, double>>[];
    for (final item in raw) {
      if (item is Map) {
        rects.add({
          'left': (item['left'] as num?)?.toDouble() ?? 0,
          'top': (item['top'] as num?)?.toDouble() ?? 0,
          'right': (item['right'] as num?)?.toDouble() ?? 0,
          'bottom': (item['bottom'] as num?)?.toDouble() ?? 0,
        });
      } else {
        try {
          final dynamic rect = item;
          rects.add({
            'left': (rect.left as num).toDouble(),
            'top': (rect.top as num).toDouble(),
            'right': (rect.right as num).toDouble(),
            'bottom': (rect.bottom as num).toDouble(),
          });
        } catch (_) {
          // Skip non-Rect entries without failing recognition.
        }
      }
    }
    return rects;
  }

  Future<String?> _persistRecognition({
    required String imagePath,
    required UnifiedResult? activeResult,
    required RoutingDecisionLog decisionLog,
  }) async {
    try {
      final repository = await ref.read(historyRepositoryProvider.future);
      final userId = ref.read(historyUserIdProvider);
      int? captureId;
      if (activeResult != null) {
        captureId = await repository.saveRecognition(
          userId: userId,
          imagePath: imagePath,
          result: activeResult,
        );
        ref.invalidate(historyProvider);
      }
      await repository.saveRoutingDecisionLog(
        userId: userId,
        log: decisionLog,
        captureId: captureId,
      );
      return null;
    } catch (e) {
      // Local persistence is best-effort so transient storage errors never
      // discard a live recognition result.
      debugPrint('History persistence failed: ${e.runtimeType}');
      return 'Result could not be saved to history.';
    }
  }

  Future<UnifiedResult?> _runLocalPipeline(
    RecognizeResponse response,
    PipelineInput input,
  ) async {
    for (final domain in response.routerOutput.selectedDomains) {
      if (domain == RecognitionDomain.text) {
        final result = await ref
            .read(recognitionTextPipelineProvider)
            .recognize(input);
        if (!result.unresolved) {
          return result;
        }
        final detail = result.warnings.isEmpty
            ? result.label ?? 'No text was detected in the input.'
            : result.warnings.join(' ');
        throw RecognitionApiException(detail);
      }

      if (domain == RecognitionDomain.packagedProduct) {
        final lookupPipeline = await ref.read(
          recognitionLookupPipelineProvider.future,
        );
        final result = await lookupPipeline.recognize(input);
        if (!result.unresolved) {
          return result;
        }
        final detail = result.warnings.isEmpty
            ? result.label ?? 'No product or publication record found.'
            : result.warnings.join(' ');
        throw RecognitionApiException(detail);
      }
    }
    return null;
  }

  /// Re-runs symbolic solving for a user-edited equation expression,
  /// flagging `user_edited: true` so the backend skips OCR/Vision parsing.
  Future<UnifiedResult> solveEditedEquation(String expression) async {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        expression,
        'expression',
        'Edited equation expression must not be empty.',
      );
    }

    final client = ref.read(recognitionApiClientProvider);
    final input = PipelineInput(
      imageReference: state.capturedImagePath ?? 'user_edited_equation',
      context: ContextEnvelope(
        textContext: trimmed,
        metadata: const {'user_edited': true},
      ),
    );

    final response = await client.recognize(
      RecognizeRequest(
        input: input,
        overrideDomain: RecognitionDomain.equation,
      ),
    );

    final result =
        response.results[RecognitionDomain.equation.wireValue] ??
        (response.results.isNotEmpty ? selectPrimaryResult(response) : null);
    if (result == null) {
      final errors = response.errors.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('; ');
      throw RecognitionApiException(
        errors.isEmpty
            ? 'Equation solving completed without returning a result.'
            : 'Equation solving failed: $errors',
      );
    }
    if (result.unresolved) {
      final detail = result.warnings.isEmpty
          ? result.label ?? 'The equation could not be solved.'
          : result.warnings.join(' ');
      throw RecognitionApiException(detail);
    }

    state = state.copyWith(
      response: response,
      activeResult: result,
      clearError: true,
    );
    return result;
  }

  /// Cancels any in-flight recognition request so stale results are ignored.
  void cancelRecognition() {
    if (!state.isRecognizing) {
      return;
    }
    _activeRequestId++;
    state = state.copyWith(isRecognizing: false);
  }

  void reset() {
    _activeRequestId++;
    state = const RecognitionState();
  }
}

/// Selects the primary result from a multi-label [RecognizeResponse],
/// preferring specific domains over generic `text` when both are present.
UnifiedResult selectPrimaryResult(RecognizeResponse response) {
  const priorityOrder = [
    RecognitionDomain.packagedProduct,
    RecognitionDomain.equation,
    RecognitionDomain.preparedFood,
    RecognitionDomain.floraFauna,
    RecognitionDomain.text,
  ];
  for (final domain in priorityOrder) {
    final result = response.results[domain.wireValue];
    if (result != null) {
      return result;
    }
  }
  return response.results.values.first;
}

/// Detects the MIME type from image magic bytes with a file-extension fallback.
String detectImageMimeType(Uint8List bytes, String imagePath) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  final lowerPath = imagePath.toLowerCase();
  if (lowerPath.endsWith('.png')) {
    return 'image/png';
  }
  if (lowerPath.endsWith('.webp')) {
    return 'image/webp';
  }
  return 'image/jpeg';
}
