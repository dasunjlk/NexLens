import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../models/barcode_results.dart';
import '../validators/checksum_validator.dart';

/// Decodes barcodes on-device and validates checksums for supported retail
/// formats (`ean13`, `upca`). Other formats are returned with `isValid: false`.
class BarcodeDecoderService {
  final BarcodeScanner scanner;
  final ChecksumValidator _validator = ChecksumValidator();

  BarcodeDecoderService({BarcodeScanner? scanner})
    : scanner = scanner ?? BarcodeScanner();

  Future<List<BarcodeResult>> decode(InputImage image) async {
    final barcodes = await scanner.processImage(image);

    return barcodes.map((barcode) {
      final value = barcode.rawValue ?? '';

      return BarcodeResult(
        value: value,
        format: barcode.format.name,
        isValid: switch (barcode.format) {
          BarcodeFormat.ean13 => _validator.validateEAN13(value),
          BarcodeFormat.upca => _validator.validateUPCA(value),
          _ => false,
        },
      );
    }).toList();
  }

  Future<void> dispose() async {
    await scanner.close();
  }
}
