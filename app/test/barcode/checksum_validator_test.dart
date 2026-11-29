import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/product/barcode/models/validators/checksum_validator.dart';

void main() {
  group('EAN-13 checksum validation', () {
    test('valid EAN-13 barcode returns true', () {
      final validator = ChecksumValidator();

      final result = validator.validateEAN13('4006381333931');

      expect(result, true);
    });

    test('invalid EAN-13 barcode returns false', () {
      final validator = ChecksumValidator();

      final result = validator.validateEAN13('4006381333932');

      expect(result, false);
    });
  });
}
