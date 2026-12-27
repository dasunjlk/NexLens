import 'dart:ui';

import '../../../../domain/pipeline/contracts.dart';
import '../../../../domain/pipeline/pipeline.dart';
import '../../ocr/models/ocr_result.dart';
import '../../ocr/services/on_device_ocr_service.dart';
import '../interfaces/text_processor.dart';
import '../models/explanation_result.dart';
import '../models/summary_result.dart';
import '../models/text_document.dart';
import 'explanation_service.dart';
import 'reading_order_service.dart';
import 'summarization_service.dart';
import 'transcription_service.dart';

/// Coordinates OCR reading order, transcription, and explicitly requested AI.
class TextPipeline implements CommonPipeline, TextProcessor {
  /// Creates a pipeline from independently injectable services.
  TextPipeline({
    ReadingOrderService? readingOrderService,
    TranscriptionService? transcriptionService,
    OnDeviceOCRService? ocrService,
    required this.summarizationService,
    required this.explanationService,
    String pipelineId = 'text_pipeline',
    String version = '0.1.0',
  }) : _readingOrderService = readingOrderService ?? ReadingOrderService(),
       _transcriptionService = transcriptionService ?? TranscriptionService(),
       _ocrService = ocrService,
       _ownsOCRService = ocrService == null,
       _metadata = PipelineMetadata(
         pipelineId: pipelineId,
         supportedDomains: const [RecognitionDomain.text],
         version: version,
         capabilities: const [
           'reading_order',
           'transcription',
           'summarization',
           'explanation',
         ],
       );

  final ReadingOrderService _readingOrderService;
  final TranscriptionService _transcriptionService;
  OnDeviceOCRService? _ocrService;
  final bool _ownsOCRService;
  final PipelineMetadata _metadata;

  /// The injected on-request summarization service.
  final SummarizationService summarizationService;

  /// The injected on-request explanation service.
  final ExplanationService explanationService;

  @override
  PipelineMetadata get metadata => _metadata;

  /// Recognizes text from OCR context or an image reference.
  ///
  /// When OCR text is not already present in [PipelineInput.context], the
  /// on-device OCR service processes the first available local image reference.
  /// Summary and explanation requests are not made by this method.
  /// Warning emitted when handwritten input is flagged (SRS FR-42).
  static const String handwritingUnsupportedWarning =
      'Handwritten text is not supported; results may be incomplete or inaccurate.';

  @override
  Future<UnifiedResult> recognize(PipelineInput input) async {
    final ocrResult = await _ocrResultFromInput(input);
    final handwritingDetected =
        ocrResult.isHandwritingDetected ||
        input.context.metadata['handwriting_detected'] == true;
    final warnings = <String>[
      if (handwritingDetected) handwritingUnsupportedWarning,
    ];
    final document = processText(ocrResult);
    if (document.transcription.isEmpty) {
      return UnifiedResult(
        label: 'No text detected',
        payload: const {'reason': 'no_text_detected'},
        confidence: 0,
        tierUsed: 'on_device_ocr',
        unresolved: true,
        uncertainty: 1,
        warnings: [...warnings, 'No text was detected in the input.'],
      );
    }

    return UnifiedResult(
      domain: RecognitionDomain.text,
      label: 'Transcribed text',
      payload: {
        'transcription': document.transcription,
        'ordered_blocks': document.orderedBlocks,
        'detected_languages': document.detectedLanguages,
      },
      confidence: 1,
      dataSource: SourceAttribution(
        sourceName: 'On-device OCR',
        sourceType: 'on_device_ocr',
      ),
      tierUsed: 'on_device_ocr',
      warnings: warnings,
    );
  }

  /// Releases an internally-created OCR recognizer.
  Future<void> dispose() async {
    final service = _ocrService;
    if (_ownsOCRService && service != null) {
      _ocrService = null;
      await service.dispose();
    }
  }

  Future<OCRResult> _ocrResultFromInput(PipelineInput input) async {
    final ocrMeta = input.context.metadata['ocr'];
    if (ocrMeta is Map) {
      final metaText = ocrMeta['text'] as String?;
      final text = metaText ?? input.context.textContext ?? '';
      final blocks = _extractStringList(ocrMeta['blocks']);
      final lines = _extractStringList(ocrMeta['lines']);
      final regionBoxes = _extractRects(
        ocrMeta['region_boxes'] ?? ocrMeta['block_boxes'],
      );
      final detectedLanguages = _extractStringList(
        ocrMeta['detected_languages'],
      );

      if (blocks.isNotEmpty ||
          lines.isNotEmpty ||
          regionBoxes.isNotEmpty ||
          detectedLanguages.isNotEmpty ||
          text.trim().isNotEmpty) {
        final resolvedBlocks = blocks.isNotEmpty
            ? blocks
            : (text.trim().isEmpty ? const <String>[] : <String>[text]);
        final resolvedLines = lines.isNotEmpty
            ? lines
            : (text.trim().isEmpty
                  ? const <String>[]
                  : text.split(RegExp(r'\r\n?|\n')));
        return OCRResult(
          text: text,
          blocks: resolvedBlocks,
          lines: resolvedLines,
          regionBoxes: regionBoxes,
          detectedLanguages: detectedLanguages,
        );
      }
    }

    final text = input.context.textContext;
    if (text != null && text.trim().isNotEmpty) {
      return OCRResult(
        text: text,
        blocks: [text],
        lines: text.split(RegExp(r'\r\n?|\n')),
      );
    }

    final imagePath = _resolveImagePath(input);
    if (imagePath == null) {
      return OCRResult.empty();
    }
    final service = _ocrService ??= OnDeviceOCRService();
    return service.recognizeText(imagePath);
  }

  List<String> _extractStringList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  List<Rect> _extractRects(Object? raw) {
    if (raw is! List) return const [];
    final boxes = <Rect>[];
    for (final item in raw) {
      if (item is Rect) {
        boxes.add(item);
      } else if (item is Map) {
        final left = (item['left'] as num?)?.toDouble();
        final top = (item['top'] as num?)?.toDouble();
        final right = (item['right'] as num?)?.toDouble();
        final bottom = (item['bottom'] as num?)?.toDouble();
        if (left != null && top != null && right != null && bottom != null) {
          boxes.add(Rect.fromLTRB(left, top, right, bottom));
        }
      }
    }
    return List.unmodifiable(boxes);
  }

  String? _resolveImagePath(PipelineInput input) {
    final candidates = [
      input.imageReference,
      input.context.sceneImageReference,
      if (input.crops.isNotEmpty) input.crops.first.reference,
      if (input.context.crops.isNotEmpty) input.context.crops.first.reference,
    ];
    for (final reference in candidates) {
      if (reference != null && reference.trim().isNotEmpty) {
        return reference.trim();
      }
    }
    return null;
  }

  @override
  TextDocument processText(OCRResult result) {
    final orderedBlocks = _readingOrderService.orderBlocks(result);
    final transcription = _transcriptionService.transcribe(
      orderedBlocks,
      fallbackLines: _readingOrderService.orderLines(result),
      fallbackText: result.text,
    );
    return TextDocument(
      transcription: transcription,
      orderedBlocks: orderedBlocks,
      detectedLanguages: result.detectedLanguages,
    );
  }

  @override
  Future<SummaryResult> summarize(TextDocument document) =>
      summarizationService.summarize(document.transcription);

  @override
  Future<ExplanationResult> explain(TextDocument document) =>
      explanationService.explain(document.transcription);
}
