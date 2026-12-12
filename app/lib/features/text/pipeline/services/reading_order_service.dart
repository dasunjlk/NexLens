import '../../ocr/models/ocr_result.dart';
import '../utils/reading_order_sorter.dart';

/// Determines reading order from OCR block bounding boxes.
class ReadingOrderService {
  ReadingOrderService({ReadingOrderSorter? sorter})
    : _sorter = sorter ?? ReadingOrderSorter();

  final ReadingOrderSorter _sorter;

  /// Returns blocks ordered top-to-bottom and left-to-right within each row.
  List<String> orderBlocks(OCRResult result) =>
      _sorter.sortBlocks(result.blocks, result.regionBoxes);

  /// Returns OCR lines in their original order.
  ///
  /// [OCRResult] does not expose line-level bounding boxes, so spatial sorting
  /// at line level is not possible without changing the OCR output model.
  List<String> orderLines(OCRResult result) => _sorter.sortLines(result.lines);
}
