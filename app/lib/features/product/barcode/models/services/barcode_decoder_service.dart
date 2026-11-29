import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../barcode_results.dart';
import '../validators/checksum_validator.dart';

class BarcodeDecoderService {
  final BarcodeScanner scanner;

  BarcodeDecoderService() : scanner = BarcodeScanner();

  Future<List<BarcodeResult>> decode(InputImage image) async {
    final barcodes = await scanner.processImage(image);
    final validator = ChecksumValidator();

    return barcodes.map((barcode) {
      final value = barcode.rawValue ?? '';

      return BarcodeResult(
        value: value,
        format: barcode.format.name,
        isValid: validator.validate(value),
      );
    }).toList();
  }

  Future<void> dispose() async {
    await scanner.close();
  }
}
