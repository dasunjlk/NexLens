import 'lookup_failure.dart';
import 'lookup_result.dart';

/// Lookup data and cache/failure metadata returned by a provider.
class LookupOutcome {
  const LookupOutcome({
    this.data,
    this.failure,
    this.isCached = false,
    this.isStale = false,
    this.fetchedAt,
  });

  final LookupResult? data;
  final LookupFailure? failure;
  final bool isCached;
  final bool isStale;
  final DateTime? fetchedAt;

  bool get isSuccess => data != null;
}
