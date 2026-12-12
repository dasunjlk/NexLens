import '../../ocr/models/ocr_result.dart';
import '../interfaces/text_processor.dart';
import '../models/explanation_result.dart';
import '../models/summary_result.dart';
import '../models/text_document.dart';
import 'explanation_service.dart';
import 'reading_order_service.dart';
import 'summarization_service.dart';
import 'transcription_service.dart';

/// Coordinates OCR reading order, transcription, and explicitly requested AI.
class TextPipeline implements TextProcessor {
  /// Creates a pipeline from independently injectable services.
  TextPipeline({
    ReadingOrderService? readingOrderService,
    TranscriptionService? transcriptionService,
    required this.summarizationService,
    required this.explanationService,
  }) : _readingOrderService = readingOrderService ?? ReadingOrderService(),
       _transcriptionService = transcriptionService ?? TranscriptionService();

  final ReadingOrderService _readingOrderService;
  final TranscriptionService _transcriptionService;

  /// The injected on-request summarization service.
  final SummarizationService summarizationService;

  /// The injected on-request explanation service.
  final ExplanationService explanationService;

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
