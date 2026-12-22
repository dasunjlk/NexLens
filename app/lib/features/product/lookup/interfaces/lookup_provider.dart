import '../models/lookup_result.dart';

/// Contract for resolving product and publication identifiers.
abstract interface class LookupProvider {
  Future<LookupResult?> lookup(String barcode);
}
