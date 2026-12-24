import 'dart:math' as math;
import 'dart:ui';

/// Sorts OCR blocks using their bounding boxes with column and skew awareness.
class ReadingOrderSorter {
  static const double _minOverlapRatio = 0.35;
  static const double _minColumnGapRatio = 0.08;

  /// Sorts blocks top-to-bottom, then left-to-right within overlapping rows.
  ///
  /// For multi-column layouts, blocks are clustered into columns first so
  /// left and right columns are not interleaved. If the boxes cannot be matched
  /// one-to-one with [blocks], their source order is retained rather than
  /// guessing at missing geometry.
  List<String> sortBlocks(List<String> blocks, List<Rect> boundingBoxes) {
    if (blocks.length != boundingBoxes.length || blocks.length < 2) {
      return List.unmodifiable(blocks);
    }

    final entries = [
      for (var index = 0; index < blocks.length; index++)
        _Block(blocks[index], boundingBoxes[index], index),
    ];

    final columns = _clusterColumns(entries);
    final ordered = <_Block>[];

    for (final column in columns) {
      ordered.addAll(_sortWithinColumn(column));
    }

    return List.unmodifiable([for (final block in ordered) block.text]);
  }

  /// Keeps OCR lines in their source order because line boxes are unavailable.
  List<String> sortLines(List<String> lines) => List.unmodifiable(lines);

  List<List<_Block>> _clusterColumns(List<_Block> entries) {
    final sortedByLeft = [...entries]
      ..sort((a, b) {
        final leftOrder = a.box.left.compareTo(b.box.left);
        return leftOrder != 0 ? leftOrder : a.box.top.compareTo(b.box.top);
      });

    final minLeft = sortedByLeft.map((e) => e.box.left).reduce(math.min);
    final maxRight = sortedByLeft.map((e) => e.box.right).reduce(math.max);
    final pageWidth = math.max(1.0, maxRight - minLeft);
    final minGap = pageWidth * _minColumnGapRatio;

    final columns = <List<_Block>>[];
    var colRight = double.negativeInfinity;

    for (final block in sortedByLeft) {
      if (columns.isEmpty) {
        columns.add([block]);
        colRight = block.box.right;
        continue;
      }

      final gap = block.box.left - colRight;
      final overlapsHorizontally = block.box.left < colRight;

      if (!overlapsHorizontally && gap > minGap) {
        columns.add([block]);
        colRight = block.box.right;
      } else {
        columns.last.add(block);
        colRight = math.max(colRight, block.box.right);
      }
    }

    // Avoid splitting into columns if any block spans across the detected gutters.
    if (columns.length >= 2 && _hasSpanningBlock(entries, columns)) {
      return [entries];
    }

    return columns.length < 2 ? [entries] : columns;
  }

  bool _hasSpanningBlock(List<_Block> entries, List<List<_Block>> columns) {
    final gutters = <(double, double)>[];
    for (var i = 0; i < columns.length - 1; i++) {
      final leftColRight = columns[i].map((b) => b.box.right).reduce(math.max);
      final rightColLeft = columns[i + 1]
          .map((b) => b.box.left)
          .reduce(math.min);
      if (rightColLeft > leftColRight) {
        gutters.add((leftColRight, rightColLeft));
      }
    }

    if (gutters.isEmpty) return false;

    for (final block in entries) {
      for (final (gutterStart, gutterEnd) in gutters) {
        if (block.box.left < gutterStart && block.box.right > gutterEnd) {
          return true;
        }
      }
    }
    return false;
  }

  List<_Block> _sortWithinColumn(List<_Block> column) {
    final sortedByTop = [...column]
      ..sort((a, b) {
        final topOrder = a.box.top.compareTo(b.box.top);
        return topOrder != 0 ? topOrder : a.box.left.compareTo(b.box.left);
      });

    final rows = <List<_Block>>[];
    for (final block in sortedByTop) {
      var placed = false;
      for (final row in rows) {
        final anchor = row.first.box;
        final overlapTop = math.max(anchor.top, block.box.top);
        final overlapBottom = math.min(anchor.bottom, block.box.bottom);
        final overlapHeight = math.max(0.0, overlapBottom - overlapTop);
        final minHeight = math.max(
          1.0,
          math.min(anchor.height, block.box.height),
        );

        if (overlapHeight / minHeight >= _minOverlapRatio) {
          row.add(block);
          placed = true;
          break;
        }
      }
      if (!placed) {
        rows.add([block]);
      }
    }

    final ordered = <_Block>[];
    for (final row in rows) {
      row.sort((a, b) {
        final leftOrder = a.box.left.compareTo(b.box.left);
        return leftOrder != 0 ? leftOrder : a.index.compareTo(b.index);
      });
      ordered.addAll(row);
    }
    return ordered;
  }
}

class _Block {
  const _Block(this.text, this.box, this.index);

  final String text;
  final Rect box;
  final int index;
}
