import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/product/barcode/validators/checksum_validator.dart';

void main() {
  final validator = ChecksumValidator();

  group('EAN-8 checksum validation', () {
    test('accepts and rejects check digits', () {
      expect(validator.validateEAN8('96385074'), true);
      expect(validator.validateEAN8('96385075'), false);
    });
  });

  group('EAN-13 checksum validation', () {
    test('valid EAN-13 barcode returns true', () {
      final result = validator.validateEAN13('4006381333931');

      expect(result, true);
    });

    test('invalid EAN-13 barcode returns false', () {
      final result = validator.validateEAN13('4006381333932');

      expect(result, false);
    });
  });

  group('UPC-A checksum validation', () {
    test('valid UPC-A barcode returns true', () {
      expect(validator.validateUPCA('036000291452'), true);
    });

    test('invalid check digit returns false', () {
      expect(validator.validateUPCA('036000291453'), false);
    });

    test('wrong length returns false', () {
      expect(validator.validateUPCA('03600029145'), false);
    });

    test('non-digits return false', () {
      expect(validator.validateUPCA('03600029145A'), false);
    });
  });

  group('UPC-E checksum validation', () {
    test('accepts and rejects expanded UPC-A check digits', () {
      expect(validator.validateUPCE('04252614'), true);
      expect(validator.validateUPCE('04252615'), false);
      expect(validator.validateUPCE('01234531'), true);
      expect(validator.validateUPCE('01234546'), true);
      expect(validator.validateUPCE('01234558'), true);
    });

    test('rejects unsupported number systems', () {
      expect(validator.validateUPCE('24252614'), false);
    });
  });

  group('ISBN-13 checksum validation', () {
    test('accepts 978 and 979 ISBN prefixes', () {
      expect(validator.validateISBN13('9780306406157'), true);
      expect(validator.validateISBN13('9791090636071'), true);
    });

    test('rejects a non-ISBN EAN-13 code', () {
      expect(validator.validateISBN13('4006381333931'), false);
    });

    test('rejects an invalid check digit', () {
      expect(validator.validateISBN13('9780306406158'), false);
    });
  });

  group('ISBN-10 checksum validation', () {
    test('accepts a numeric check digit', () {
      expect(validator.validateISBN10('0306406152'), true);
    });

    test('accepts X as the check digit', () {
      expect(validator.validateISBN10('080442957X'), true);
    });

    test('accepts lowercase x as the check digit (BUG-032)', () {
      expect(validator.validateISBN10('080442957x'), true);
    });

    test('rejects an invalid check digit', () {
      expect(validator.validateISBN10('0306406153'), false);
    });

    test('rejects non-digits before the check digit', () {
      expect(validator.validateISBN10('0A06406152'), false);
    });
  });

  group('generic checksum validation', () {
    test('routes 10, 12, and 13 character codes', () {
      expect(validator.validate('96385074'), true);
      expect(validator.validate('04252614'), true);
      expect(validator.validate('080442957X'), true);
      expect(validator.validate('036000291452'), true);
      expect(validator.validate('9780306406157'), true);
      expect(validator.validate('4006381333931'), true);
    });

    test('rejects unsupported lengths, empty input, and non-numeric codes', () {
      expect(validator.validate(''), false);
      expect(validator.validate('12345678901'), false);
      expect(validator.validate('03600029145A'), false);
    });
  });
}
