import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../domain/pipeline/contracts.dart';
import '../product/barcode/models/barcode_results.dart';
import '../product/barcode/services/barcode_decoder_service.dart';
import '../text/ocr/models/ocr_result.dart';
import '../text/ocr/services/on_device_ocr_service.dart';
import 'prefilter_config.dart';
import 'router_strategy.dart';

/// Deterministic pre-filter router strategy (ADR-05; AI/ML §4.5).
///
/// Runs on-device barcode decoding (T011) and OCR (T017) first to resolve
/// clear cases without invoking a vision model, returning `unresolved = true`
/// when no deterministic signal meets the configurable threshold.
class DeterministicPrefilterRouter implements BaseRouterStrategy {
  DeterministicPrefilterRouter({
    BarcodeDecoderService? barcodeDecoder,
    OnDeviceOCRService? ocrService,
    PrefilterConfig? config,
  }) : _barcodeDecoder = barcodeDecoder ?? BarcodeDecoderService(),
       _ocrService = ocrService ?? OnDeviceOCRService(),
       config = config ?? PrefilterConfig(),
       _metadata = RouterStrategyMetadata(
         strategyId: 'deterministic_prefilter',
         strategyType: RouterStrategy.deterministicPrefilter,
         version: (config ?? PrefilterConfig()).modelVersion,
         description: 'On-device barcode checksum and OCR heuristic pre-filter',
       );

  final BarcodeDecoderService _barcodeDecoder;
  final OnDeviceOCRService _ocrService;
  final PrefilterConfig config;
  final RouterStrategyMetadata _metadata;

  static const Set<String> _strongMathOperators = {
    '=',
    '+',
    '×',
    '÷',
    '√',
    '∫',
    '∑',
    '∏',
    '≈',
    '≠',
    '≤',
    '≥',
    '±',
    '^',
  };

  static const Set<String> _allMathChars = {
    ..._strongMathOperators,
    '-',
    '*',
    '/',
    '(',
    ')',
  };

  static final RegExp _weakMathPattern = RegExp(
    r'(?:(?<![A-Za-z])[A-Za-z](?![A-Za-z])\s*[-/]\s*[A-Za-z0-9]+'
    r'|[0-9]+\s*[-/]\s*(?<![A-Za-z])[A-Za-z](?![A-Za-z])'
    r'|[0-9]+\s*/\s*[0-9]+)',
  );
  static final RegExp _proseWordPattern = RegExp(r'^[A-Za-z]{3,}$');
  static const double _minProseWordRatio = 0.35;

  @override
  RouterStrategyMetadata get metadata => _metadata;

  @override
  Future<RouterOutput> route(
    PipelineInput pipelineInput, {
    double? threshold,
  }) async {
    final stopwatch = Stopwatch()..start();
    final effectiveThreshold = threshold ?? config.threshold;
    final imagePath = _resolveImagePath(pipelineInput);

    final barcodes = await _safeDecodeBarcodes(imagePath);
    final ocrResult = await _safeRecognizeText(imagePath);

    final candidates = scoreSignals(
      barcodes: barcodes,
      ocrResult: ocrResult,
      config: config,
    );

    stopwatch.stop();
    return RouterOutput(
      strategy: RouterStrategy.deterministicPrefilter,
      candidates: candidates,
      threshold: effectiveThreshold,
      modelVersion: config.modelVersion,
      latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
    );
  }

  /// Pure deterministic scoring function shared across unit tests and fixtures.
  static List<RouterCandidate> scoreSignals({
    required List<BarcodeResult> barcodes,
    required OCRResult ocrResult,
    required PrefilterConfig config,
  }) {
    final candidates = <RouterCandidate>[];

    final validBarcodes = barcodes.where((b) => b.isValid).toList();
    if (validBarcodes.isNotEmpty) {
      final primary = validBarcodes.first;
      candidates.add(
        RouterCandidate(
          domain: RecognitionDomain.packagedProduct,
          confidence: config.validBarcodeConfidence,
          label: primary.format,
          rationale: 'valid_barcode:${primary.format}',
        ),
      );
    } else if (barcodes.isNotEmpty) {
      final first = barcodes.first;
      candidates.add(
        RouterCandidate(
          domain: RecognitionDomain.packagedProduct,
          confidence: config.invalidBarcodeConfidence,
          label: first.format,
          rationale: 'unverified_barcode:${first.format}',
        ),
      );
    }

    final trimmedText = ocrResult.text.trim();
    if (trimmedText.isNotEmpty) {
      final hasSufficientText = trimmedText.length >= config.minTextChars;

      final isMathHeavy = _isMathHeavy(trimmedText, config);
      if (isMathHeavy) {
        candidates.add(
          RouterCandidate(
            domain: RecognitionDomain.equation,
            confidence: config.mathSymbolConfidence,
            rationale: 'ocr_math_symbols',
          ),
        );
        if (trimmedText.length >= config.minTextChars * 2 &&
            _proseWordRatio(trimmedText) >= _minProseWordRatio) {
          final textConfidence =
              config.ocrTextConfidence < config.mathSymbolConfidence
              ? config.ocrTextConfidence
              : config.mathSymbolConfidence;
          candidates.add(
            RouterCandidate(
              domain: RecognitionDomain.text,
              confidence: textConfidence,
              rationale: 'ocr_text_detected',
            ),
          );
        }
      } else if (hasSufficientText) {
        candidates.add(
          RouterCandidate(
            domain: RecognitionDomain.text,
            confidence: config.ocrTextConfidence,
            rationale: 'ocr_text_detected',
          ),
        );
      }
    }

    return candidates;
  }

  static double _proseWordRatio(String text) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    var total = 0;
    var proseCount = 0;
    for (final token in tokens) {
      total++;
      final cleaned = token.replaceAll(
        RegExp(r'''^[.,;:!?"'()\[\]{}]+|[.,;:!?"'()\[\]{}]+$'''),
        '',
      );
      if (_proseWordPattern.hasMatch(cleaned)) {
        proseCount++;
      }
    }
    if (total == 0) {
      return 0.0;
    }
    return proseCount / total;
  }

  static bool _isMathHeavy(String text, PrefilterConfig config) {
    final nonWhitespace = text.replaceAll(RegExp(r'\s+'), '');
    if (nonWhitespace.length < config.minMathChars) {
      return false;
    }

    var hasStrongOperator = false;
    var mathCharCount = 0;
    for (var i = 0; i < nonWhitespace.length; i++) {
      final ch = nonWhitespace[i];
      if (_strongMathOperators.contains(ch)) {
        hasStrongOperator = true;
      }
      if (_allMathChars.contains(ch)) {
        mathCharCount++;
      }
    }

    final hasWeakMath = _weakMathPattern.hasMatch(text);
    if (!hasStrongOperator && !hasWeakMath) {
      return false;
    }
    final ratio = mathCharCount / nonWhitespace.length;
    return ratio >= config.mathSymbolRatioThreshold;
  }

  Future<List<BarcodeResult>> _safeDecodeBarcodes(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      return await _barcodeDecoder.decode(inputImage);
    } on Exception {
      return const [];
    }
  }

  Future<OCRResult> _safeRecognizeText(String imagePath) async {
    try {
      return await _ocrService.recognizeText(imagePath);
    } on Exception {
      return OCRResult.empty();
    }
  }

  String _resolveImagePath(PipelineInput input) {
    final candidates = [
      input.imageReference,
      input.context.sceneImageReference,
      if (input.crops.isNotEmpty) input.crops.first.reference,
      if (input.context.crops.isNotEmpty) input.context.crops.first.reference,
    ];
    for (final path in candidates) {
      if (path != null && path.trim().isNotEmpty) {
        return path;
      }
    }
    throw ArgumentError('PipelineInput must include an image path or crop');
  }
}
