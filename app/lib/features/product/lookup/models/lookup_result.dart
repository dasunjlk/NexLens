import 'lookup_type.dart';

/// A normalized product or publication result returned by the lookup pipeline.
class LookupResult {
  LookupResult({
    required this.barcode,
    LookupType? type,
    LookupType? lookupType,
    Object? data,
    Object? value,
    Object? payload,
    Object? product,
    Object? book,
    Object? bookInfo,
    String? sourceName,
    String? source,
    this.sourceUrl,
    this.sourceType,
    this.licence,
  }) : type = type ?? lookupType ?? (throw ArgumentError.notNull('type')),
       data = data ?? value ?? payload ?? product ?? book ?? bookInfo,
       sourceName = sourceName ?? source;

  final String barcode;
  final LookupType type;
  final Object? data;
  final String? sourceName;
  final String? sourceUrl;
  final String? sourceType;
  final String? licence;

  LookupType get lookupType => type;
  Object? get payload => data;
  Object? get result => data;
  Object? get resultData => data;
  String? get sourceAttribution => sourceName;
}
