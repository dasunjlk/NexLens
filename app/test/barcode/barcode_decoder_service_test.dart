import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:nexlens/features/product/barcode/services/barcode_decoder_service.dart';

void main() {
  test(
    'decodes supported formats into results and disposes the scanner',
    () async {
      final scanner = FakeBarcodeScanner([
        _barcode(BarcodeFormat.ean13, '4006381333931'),
        _barcode(BarcodeFormat.upca, '036000291452'),
        _barcode(BarcodeFormat.qrCode, '4006381333931'),
        _barcode(BarcodeFormat.ean13, null),
      ]);
      final service = BarcodeDecoderService(scanner: scanner);
      final image = InputImage.fromFilePath('test-image');

      final results = await service.decode(image);

      expect(scanner.processedImage, same(image));
      expect(
        results.map((result) => (result.value, result.format, result.isValid)),
        [
          ('4006381333931', 'ean13', true),
          ('036000291452', 'upca', true),
          ('4006381333931', 'qrCode', false),
          ('', 'ean13', false),
        ],
      );

      await service.dispose();

      expect(scanner.closeCount, 1);
    },
  );
}

class FakeBarcodeScanner extends BarcodeScanner {
  FakeBarcodeScanner(this.barcodes);

  final List<Barcode> barcodes;
  InputImage? processedImage;
  int closeCount = 0;

  @override
  Future<List<Barcode>> processImage(InputImage inputImage) async {
    processedImage = inputImage;
    return barcodes;
  }

  @override
  Future<void> close() async {
    closeCount++;
  }
}

Barcode _barcode(BarcodeFormat format, String? rawValue) {
  return Barcode(
    type: BarcodeType.product,
    format: format,
    displayValue: rawValue,
    rawValue: rawValue,
    rawBytes: null,
    boundingBox: Rect.zero,
    cornerPoints: const [],
    value: null,
  );
}
