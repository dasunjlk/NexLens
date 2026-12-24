import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/text/pipeline/services/transcription_service.dart';
import 'package:nexlens/features/text/pipeline/utils/reading_order_sorter.dart';

void main() {
  group('ReadingOrderSorter', () {
    test(
      'orders two-column blocks column-by-column instead of interleaving',
      () {
        final sorter = ReadingOrderSorter();
        final blocks = ['Col1 A', 'Col2 A', 'Col1 B', 'Col2 B'];
        final boxes = [
          const Rect.fromLTRB(10, 10, 180, 60),
          const Rect.fromLTRB(260, 12, 440, 62),
          const Rect.fromLTRB(10, 90, 180, 140),
          const Rect.fromLTRB(260, 95, 440, 145),
        ];

        expect(sorter.sortBlocks(blocks, boxes), [
          'Col1 A',
          'Col1 B',
          'Col2 A',
          'Col2 B',
        ]);
      },
    );

    test('tolerates slight page skew within the same row', () {
      final sorter = ReadingOrderSorter();
      final blocks = ['Right skewed', 'Left'];
      final boxes = [
        const Rect.fromLTRB(220, 16, 360, 48),
        const Rect.fromLTRB(20, 10, 160, 44),
      ];

      expect(sorter.sortBlocks(blocks, boxes), ['Left', 'Right skewed']);
    });
  });

  group('TranscriptionService', () {
    test('reflows wrapped prose and de-hyphenates soft line breaks', () {
      final service = TranscriptionService();
      final output = service.transcribe([
        'This is a docu-\nment with soft-\nwrapped prose.',
      ]);

      expect(output, 'This is a document with softwrapped prose.');
    });

    test('preserves bullet lists and table rows', () {
      final service = TranscriptionService();
      final output = service.transcribe([
        '- First item\n- Second item\n| A | B |\n| 1 | 2 |',
      ]);

      expect(output, '- First item\n- Second item\n| A | B |\n| 1 | 2 |');
    });
  });
}
