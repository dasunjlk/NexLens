enum LookupFailureType {
  offline,
  timeout,
  rateLimited,
  serverError,
  cacheMiss,
  unknown,
}

class LookupFailure implements Exception {
  const LookupFailure(this.type, {this.message, this.statusCode});

  final LookupFailureType type;
  final String? message;
  final int? statusCode;

  @override
  String toString() =>
      'LookupFailure(${type.name}${statusCode == null ? '' : ', HTTP $statusCode'}'
      '${message == null ? '' : ': $message'})';
}
