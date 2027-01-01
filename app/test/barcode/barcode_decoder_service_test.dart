import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:nexlens/features/product/barcode/models/barcode_results.dart';
import 'package:nexlens/features/product/barcode/services/barcode_decoder_service.dart';

void main() {
  test(
    'decodes supported formats into results and disposes the scanner',
    () async {
      final scanner = FakeBarcodeScanner([
        _barcode(BarcodeFormat.ean13, '4006381333931'),
        _barcode(BarcodeFormat.upca, '036000291452'),
        _barcode(BarcodeFormat.ean8, '96385074'),
        _barcode(BarcodeFormat.upce, '04252614'),
        _barcode(BarcodeFormat.ean13, '9780306406157', type: BarcodeType.isbn),
        _barcode(BarcodeFormat.ean13, '0306406152', type: BarcodeType.isbn),
        _barcode(BarcodeFormat.qrCode, 'https://example.test'),
        _barcode(BarcodeFormat.qrCode, null, type: BarcodeType.url),
        _barcode(BarcodeFormat.qrCode, 'plain QR text', type: BarcodeType.text),
        _barcode(
          BarcodeFormat.qrCode,
          'WIFI:T:WPA;S:Office;P:secret;;',
          type: BarcodeType.wifi,
        ),
        _barcode(
          BarcodeFormat.qrCode,
          'BEGIN:VCARD\nFN:Example\nEND:VCARD',
          type: BarcodeType.contactInfo,
        ),
        _barcode(BarcodeFormat.code128, 'industrial-code'),
        _barcode(BarcodeFormat.code39, 'code-39'),
        _barcode(BarcodeFormat.code93, 'code-93'),
        _barcode(BarcodeFormat.itf, '123456'),
        _barcode(BarcodeFormat.codabar, 'A123B'),
        _barcode(BarcodeFormat.dataMatrix, 'matrix'),
        _barcode(BarcodeFormat.pdf417, 'pdf417'),
        _barcode(BarcodeFormat.aztec, 'aztec'),
        _barcode(BarcodeFormat.ean13, null),
      ]);
      final service = BarcodeDecoderService(scanner: scanner);
      final image = InputImage.fromFilePath('test-image');

      final results = await service.decode(image);

      expect(scanner.processedImages.single, same(image));
      expect(
        results.map(
          (result) =>
              (result.value, result.format, result.isValid, result.category),
        ),
        [
          ('4006381333931', 'ean13', true, BarcodeCategory.retail),
          ('036000291452', 'upca', true, BarcodeCategory.retail),
          ('96385074', 'ean8', true, BarcodeCategory.retail),
          ('04252614', 'upce', true, BarcodeCategory.retail),
          ('9780306406157', 'ean13', true, BarcodeCategory.publication),
          ('0306406152', 'ean13', true, BarcodeCategory.publication),
          ('https://example.test', 'qrCode', true, BarcodeCategory.qr),
          ('', 'qrCode', false, BarcodeCategory.qr),
          ('plain QR text', 'qrCode', true, BarcodeCategory.qr),
          (
            'WIFI:T:WPA;S:Office;P:secret;;',
            'qrCode',
            true,
            BarcodeCategory.qr,
          ),
          (
            'BEGIN:VCARD\nFN:Example\nEND:VCARD',
            'qrCode',
            true,
            BarcodeCategory.qr,
          ),
          ('industrial-code', 'code128', true, BarcodeCategory.other),
          ('code-39', 'code39', true, BarcodeCategory.other),
          ('code-93', 'code93', true, BarcodeCategory.other),
          ('123456', 'itf', true, BarcodeCategory.other),
          ('A123B', 'codabar', true, BarcodeCategory.other),
          ('matrix', 'dataMatrix', true, BarcodeCategory.other),
          ('pdf417', 'pdf417', true, BarcodeCategory.other),
          ('aztec', 'aztec', true, BarcodeCategory.other),
          ('', 'ean13', false, BarcodeCategory.retail),
        ],
      );

      await service.dispose();

      expect(scanner.closeCount, 1);
    },
  );

  test('retries exactly once with preprocessing after an empty decode', () async {
    final preprocessed = File(
      '${Directory.systemTemp.path}/barcode-retry-test-${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await preprocessed.writeAsBytes([1, 2, 3]);
    var preprocessCalls = 0;
    final scanner = FakeBarcodeScanner(
      const [],
      responses: [
        const [],
        [_barcode(BarcodeFormat.qrCode, 'retry-result')],
      ],
    );
    final service = BarcodeDecoderService(
      scanner: scanner,
      preprocess: (_) async {
        preprocessCalls++;
        return preprocessed;
      },
    );

    final results = await service.decode(
      InputImage.fromFilePath('first-image'),
    );

    expect(preprocessCalls, 1);
    expect(scanner.processedImages, hasLength(2));
    expect(scanner.processedImages.last.filePath, preprocessed.path);
    expect(results.single.value, 'retry-result');
    expect(await preprocessed.exists(), isFalse);
    await service.dispose();
  });
}

class FakeBarcodeScanner extends BarcodeScanner {
  FakeBarcodeScanner(this.barcodes, {this.responses});

  final List<Barcode> barcodes;
  final List<List<Barcode>>? responses;
  final List<InputImage> processedImages = [];
  int closeCount = 0;

  @override
  Future<List<Barcode>> processImage(InputImage inputImage) async {
    processedImages.add(inputImage);
    final responseIndex = processedImages.length - 1;
    if (responses != null && responseIndex < responses!.length) {
      return responses![responseIndex];
    }
    return barcodes;
  }

  @override
  Future<void> close() async {
    closeCount++;
  }
}

Barcode _barcode(
  BarcodeFormat format,
  String? rawValue, {
  BarcodeType type = BarcodeType.product,
}) {
  return Barcode(
    type: type,
    format: format,
    displayValue: rawValue,
    rawValue: rawValue,
    rawBytes: null,
    boundingBox: Rect.zero,
    cornerPoints: const [],
    value: null,
  );
}
