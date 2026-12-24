import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../../data/local/database_provider.dart';
import '../../../domain/pipeline/contracts.dart';
import '../../auth/providers/auth_provider.dart';
import '../../history/providers/history_provider.dart';
import '../../product/barcode/services/barcode_decoder_service.dart';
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
    accessTokenProvider: () async =>
        ref.read(authProvider).session?.accessToken,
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
  final repository = CachedLookupRepository(database: database);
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
      clearDetectedText: true,
    );

    try {
      final imageBytes = await File(imagePath).readAsBytes();
      if (imageBytes.isEmpty) {
        throw const FormatException('Captured image is empty.');
      }

      final barcodes = await ref
          .read(recognitionBarcodeDecoderProvider)
          .decode(InputImage.fromFilePath(imagePath));
      final ocrResult = await ref
          .read(recognitionOcrServiceProvider)
          .recognizeText(imagePath);
      final client = ref.read(recognitionApiClientProvider);
      final dynamic rawOcr = ocrResult;
      final ocrMetadata = <String, Object?>{
        'text': ocrResult.text,
        'blocks': ocrResult.blocks,
        'lines': ocrResult.lines,
        'region_boxes': _serializeRects(_tryReadDynamic(rawOcr, 'regionBoxes')),
        'block_boxes': _serializeRects(
          _tryReadDynamic(rawOcr, 'blockBoxes') ??
              _tryReadDynamic(rawOcr, 'boundingBoxes'),
        ),
        'detected_languages': _tryReadDynamic(rawOcr, 'detectedLanguages'),
      };
      final context = ContextEnvelope(
        sceneImageReference: imagePath,
        textContext: ocrResult.text,
        metadata: {
          'image_base64': base64Encode(imageBytes),
          'image_mime_type': 'image/jpeg',
          'barcodes': barcodes
              .map(
                (barcode) => {
                  'value': barcode.value,
                  'format': barcode.format,
                  'is_valid': barcode.isValid,
                },
              )
              .toList(growable: false),
          'ocr': ocrMetadata,
        },
      );
      final input = PipelineInput(imageReference: imagePath, context: context);
      final prefilterRequest = RecognizeRequest(
        input: input,
        strategyId: RouterStrategy.deterministicPrefilter.wireValue,
        overrideDomain: overrideDomain,
      );

      var response = await client.recognize(prefilterRequest);
      if (overrideDomain == null &&
          response.action == RoutingAction.generalDescriptionOnly) {
        response = await client.recognize(
          RecognizeRequest(
            input: input,
            strategyId: RouterStrategy.visionClassifier.wireValue,
          ),
        );
      }

      UnifiedResult? activeResult;

      if (response.action == RoutingAction.autoDispatch) {
        if (response.results.isNotEmpty) {
          final result = response.results.values.first;
          if (result.unresolved) {
            final detail = result.warnings.isEmpty
                ? result.label ??
                      'The recognition pipeline could not resolve this image.'
                : result.warnings.join(' ');
            throw RecognitionApiException(detail);
          }
          activeResult = result;
        } else {
          activeResult = await _runLocalPipeline(response, input);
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

      await _persistRecognition(
        imagePath: imagePath,
        activeResult: activeResult,
        decisionLog: decisionLog,
      );

      state = state.copyWith(
        isRecognizing: false,
        detectedTextPreview: ocrResult.text,
        response: response,
        activeResult: activeResult,
        routingLogs: List<RoutingDecisionLog>.unmodifiable([
          ...state.routingLogs,
          decisionLog,
        ]),
      );
    } catch (e) {
      state = state.copyWith(isRecognizing: false, errorMessage: e.toString());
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

  Future<void> _persistRecognition({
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
    } catch (_) {
      // Local persistence is best-effort so transient storage errors never
      // discard a live recognition result.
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

  void reset() {
    state = const RecognitionState();
  }
}
