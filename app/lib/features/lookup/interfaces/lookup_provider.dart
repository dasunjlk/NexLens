import '../models/lookup_result.dart';

/// A provider that resolves a barcode into a lookup result.
abstract interface class LookupProvider {
  Future<LookupResult?> lookup(String barcode);
}
