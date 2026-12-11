import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/lookup/interfaces/lookup_provider.dart';
import 'package:nexlens/features/lookup/models/lookup_result.dart';
import 'package:nexlens/features/lookup/models/lookup_type.dart';
import 'package:nexlens/features/lookup/services/lookup_pipeline.dart';

class _RecordingProvider implements LookupProvider {
  _RecordingProvider(this.result);

  final LookupResult? result;
  String? lookedUpBarcode;

  @override
  Future<LookupResult?> lookup(String barcode) async {
    lookedUpBarcode = barcode;
    return result;
  }
}

void main() {
  group('LookupPipeline', () {
    test('routes valid ISBN-13 barcodes to publication lookup', () async {
      final publication = _RecordingProvider(
        LookupResult(
          barcode: '9780547928227',
          type: LookupType.publication,
          data: 'The Hobbit',
          sourceName: 'Open Library',
        ),
      );
      final product = _RecordingProvider(
        LookupResult(
          barcode: '1234567890123',
          type: LookupType.product,
          data: 'Product',
          sourceName: 'Open Food Facts',
        ),
      );
      final pipeline = LookupPipeline(
        productProvider: product,
        publicationProvider: publication,
      );

      final result = await pipeline.lookup('978-0-547-92822-7');

      expect(result?.type, LookupType.publication);
      expect(publication.lookedUpBarcode, '978-0-547-92822-7');
      expect(product.lookedUpBarcode, isNull);
    });

    test('routes ISBN-10 barcodes to publication lookup', () {
      expect(LookupPipeline.isIsbn('0-8044-2957-X'), isTrue);
    });

    test('routes non-ISBN barcodes to product lookup', () async {
      final publication = _RecordingProvider(null);
      final product = _RecordingProvider(
        LookupResult(
          barcode: '1234567890128',
          type: LookupType.product,
          data: 'Product',
          sourceName: 'Open Food Facts',
        ),
      );
      final pipeline = LookupPipeline(
        productProvider: product,
        publicationProvider: publication,
      );

      final result = await pipeline.lookup('1234567890128');

      expect(result?.type, LookupType.product);
      expect(product.lookedUpBarcode, '1234567890128');
      expect(publication.lookedUpBarcode, isNull);
    });
  });
}
