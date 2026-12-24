import 'dart:ui';

/// Sorts OCR blocks using their available bounding boxes.
class ReadingOrderSorter {
  /// Sorts blocks top-to-bottom, then left-to-right within overlapping rows.
  ///
  /// If the boxes cannot be matched one-to-one with [blocks], their source
  /// order is retained rather than guessing at missing geometry.
  List<String> sortBlocks(List<String> blocks, List<Rect> boundingBoxes) {
    if (blocks.length != boundingBoxes.length || blocks.length < 2) {
      return List.unmodifiable(blocks);
    }

    final sortedByTop =
        [
          for (var index = 0; index < blocks.length; index++)
            _Block(blocks[index], boundingBoxes[index], index),
        ]..sort((a, b) {
          final topOrder = a.box.top.compareTo(b.box.top);
          return topOrder != 0 ? topOrder : a.index.compareTo(b.index);
        });

    final rows = <List<_Block>>[];
    var rowBottom = double.negativeInfinity;
    for (final block in sortedByTop) {
      if (rows.isEmpty || block.box.top >= rowBottom) {
        rows.add([block]);
        rowBottom = block.box.bottom;
      } else {
        rows.last.add(block);
        if (block.box.bottom > rowBottom) {
          rowBottom = block.box.bottom;
        }
      }
    }

    return List.unmodifiable([
      for (final row
          in rows..forEach(
            (row) => row.sort((a, b) {
              final leftOrder = a.box.left.compareTo(b.box.left);
              return leftOrder != 0 ? leftOrder : a.index.compareTo(b.index);
            }),
          ))
        for (final block in row) block.text,
    ]);
  }

  /// Keeps OCR lines in their source order because line boxes are unavailable.
  List<String> sortLines(List<String> lines) => List.unmodifiable(lines);
}

class _Block {
  const _Block(this.text, this.box, this.index);

  final String text;
  final Rect box;
  final int index;
}
