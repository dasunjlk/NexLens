import '../models/lookup_outcome.dart';

/// Contract for resolving product and publication identifiers.
abstract interface class LookupProvider {
  Future<LookupOutcome> lookup(String barcode);
}
