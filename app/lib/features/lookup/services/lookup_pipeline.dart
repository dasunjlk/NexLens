import '../../product/barcode/validators/checksum_validator.dart';
import '../interfaces/lookup_provider.dart';
import '../models/lookup_result.dart';
import '../providers/product_lookup_provider.dart';
import '../providers/publication_lookup_provider.dart';

/// Routes a barcode to the product or publication lookup provider.
class LookupPipeline {
  LookupPipeline({
    LookupProvider? productProvider,
    LookupProvider? publicationProvider,
    LookupProvider? productLookupProvider,
    LookupProvider? publicationLookupProvider,
  }) : productProvider =
           productProvider ?? productLookupProvider ?? ProductLookupProvider(),
       publicationProvider =
           publicationProvider ??
           publicationLookupProvider ??
           PublicationLookupProvider();

  final LookupProvider productProvider;
  final LookupProvider publicationProvider;

  /// Returns true when [barcode] is a valid ISBN-10 or ISBN-13.
  static bool isIsbn(String barcode) {
    final normalized = barcode.trim().replaceAll(RegExp(r'[\s-]'), '');
    final validator = ChecksumValidator();
    return validator.validateISBN10(normalized) ||
        validator.validateISBN13(normalized);
  }

  static bool isISBN(String barcode) => isIsbn(barcode);

  bool isIsbnBarcode(String barcode) => isIsbn(barcode);

  Future<LookupResult?> lookup(String barcode) {
    return isIsbn(barcode)
        ? publicationProvider.lookup(barcode)
        : productProvider.lookup(barcode);
  }

  Future<LookupResult?> lookupBarcode(String barcode) => lookup(barcode);
}
