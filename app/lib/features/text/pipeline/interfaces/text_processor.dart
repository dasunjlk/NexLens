import '../../ocr/models/ocr_result.dart';
import '../models/explanation_result.dart';
import '../models/summary_result.dart';
import '../models/text_document.dart';

/// Processes recognized OCR text into a document and optional AI assistance.
abstract interface class TextProcessor {
  /// Orders and transcribes OCR output without making an AI request.
  TextDocument processText(OCRResult result);

  /// Summarizes [document] when explicitly requested.
  Future<SummaryResult> summarize(TextDocument document);

  /// Explains [document] when explicitly requested.
  Future<ExplanationResult> explain(TextDocument document);
}
