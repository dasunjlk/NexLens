enum BarcodeCategory { retail, publication, qr, other }

class BarcodeResult {
  final String value;
  final String format;
  final bool isValid;
  final BarcodeCategory category;
  final String? payloadType;

  BarcodeResult({
    required this.value,
    required this.format,
    required this.isValid,
    this.category = BarcodeCategory.retail,
    this.payloadType,
  });
}
