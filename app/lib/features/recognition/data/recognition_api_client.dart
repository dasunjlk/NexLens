import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../domain/pipeline/contracts.dart';
import '../../router/uncertainty_policy.dart';

typedef AccessTokenProvider = FutureOr<String?> Function();

class RecognizeRequest {
  RecognizeRequest({
    required this.input,
    this.strategyId,
    this.threshold,
    this.overrideDomain,
  });

  final PipelineInput input;
  final String? strategyId;
  final double? threshold;
  final RecognitionDomain? overrideDomain;

  Map<String, Object?> toJson() => {
    'input': input.toJson(),
    if (strategyId != null) 'strategy_id': strategyId,
    if (threshold != null) 'threshold': threshold,
    if (overrideDomain != null) 'override_domain': overrideDomain!.wireValue,
  };
}

class RecognizeResponse {
  RecognizeResponse({
    required this.action,
    required this.routerOutput,
    this.promptCandidates = const [],
    this.generalDescriptionFallback = true,
    this.results = const {},
    this.errors = const {},
  });

  final RoutingAction action;
  final RouterOutput routerOutput;
  final List<RouterCandidate> promptCandidates;
  final bool generalDescriptionFallback;
  final Map<String, UnifiedResult> results;
  final Map<String, String> errors;

  Map<String, Object?> toJson() => {
    'action': action.wireValue,
    'router_output': routerOutput.toJson(),
    'prompt_candidates': promptCandidates
        .map((candidate) => candidate.toJson())
        .toList(),
    'general_description_fallback': generalDescriptionFallback,
    'results': results.map((key, value) => MapEntry(key, value.toJson())),
    'errors': errors,
  };

  factory RecognizeResponse.fromJson(Map<String, Object?> json) {
    final rawAction = json['action'];
    if (rawAction is! String) {
      throw FormatException('action must be a string: $rawAction');
    }
    RoutingAction? action;
    for (final candidate in RoutingAction.values) {
      if (candidate.wireValue == rawAction) {
        action = candidate;
        break;
      }
    }
    if (action == null) {
      throw FormatException('Unknown routing action: $rawAction');
    }

    final rawRouterOutput = json['router_output'];
    if (rawRouterOutput is! Map) {
      throw const FormatException('router_output must be an object');
    }
    final routerOutput = RouterOutput.fromJson(
      Map<String, Object?>.from(rawRouterOutput),
    );

    final rawPromptCandidates = json['prompt_candidates'];
    if (rawPromptCandidates != null && rawPromptCandidates is! List) {
      throw const FormatException('prompt_candidates must be a list');
    }
    final promptCandidates = rawPromptCandidates == null
        ? <RouterCandidate>[]
        : (rawPromptCandidates as List<dynamic>).map((e) {
            if (e is! Map) {
              throw const FormatException(
                'prompt_candidates items must be objects',
              );
            }
            return RouterCandidate.fromJson(Map<String, Object?>.from(e));
          }).toList();

    final rawResults = json['results'];
    if (rawResults != null && rawResults is! Map) {
      throw const FormatException('results must be an object');
    }
    final results = <String, UnifiedResult>{};
    if (rawResults is Map) {
      for (final entry in rawResults.entries) {
        if (entry.key is! String || entry.value is! Map) {
          throw const FormatException(
            'results entries must map string to object',
          );
        }
        results[entry.key as String] = UnifiedResult.fromJson(
          Map<String, Object?>.from(entry.value as Map),
        );
      }
    }

    final rawErrors = json['errors'];
    if (rawErrors != null && rawErrors is! Map) {
      throw const FormatException('errors must be an object');
    }
    final errors = <String, String>{};
    if (rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        if (entry.key is! String) {
          throw const FormatException('errors keys must be strings');
        }
        errors[entry.key as String] = entry.value.toString();
      }
    }

    final rawFallback = json['general_description_fallback'];
    if (rawFallback != null && rawFallback is! bool) {
      throw const FormatException(
        'general_description_fallback must be a boolean',
      );
    }

    return RecognizeResponse(
      action: action,
      routerOutput: routerOutput,
      promptCandidates: promptCandidates,
      generalDescriptionFallback: rawFallback as bool? ?? true,
      results: results,
      errors: errors,
    );
  }
}

class RecognitionApiException implements Exception {
  final String message;
  final int? statusCode;

  RecognitionApiException(this.message, {this.statusCode});

  @override
  String toString() =>
      'RecognitionApiException: $message (status: $statusCode)';
}

typedef DiagnosticLogger = void Function(String message);

void _defaultDiagnosticLogger(String message) {
  debugPrint(message);
}

class RecognitionApiClient {
  final Uri baseUri;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final AccessTokenProvider? accessTokenProvider;
  final AccessTokenProvider? tokenRefresher;
  final Duration timeout;
  final DiagnosticLogger _diagnosticLogger;

  RecognitionApiClient({
    String baseUrl = 'http://localhost:8000',
    http.Client? httpClient,
    this.accessTokenProvider,
    this.tokenRefresher,
    this.timeout = const Duration(seconds: 30),
    DiagnosticLogger? diagnosticLogger,
  }) : baseUri = Uri.parse(baseUrl),
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _diagnosticLogger = diagnosticLogger ?? _defaultDiagnosticLogger {
    if ((baseUri.scheme != 'https' && baseUri.scheme != 'http') ||
        !baseUri.hasAuthority) {
      throw ArgumentError.value(baseUri, 'baseUrl', 'Must be an absolute URI');
    }
    if (kReleaseMode && baseUri.scheme != 'https') {
      throw ArgumentError.value(
        baseUri,
        'baseUrl',
        'Must use HTTPS in release mode.',
      );
    }
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout', 'Must be positive');
    }
  }

  Future<RecognizeResponse> recognize(
    RecognizeRequest request, {
    String? authToken,
  }) async {
    final url = baseUri.resolve('/v1/recognize');
    final providedToken = authToken?.trim();
    final token =
        providedToken ??
        (accessTokenProvider != null
            ? (await accessTokenProvider!.call())?.trim()
            : null);
    if ((authToken != null || accessTokenProvider != null) &&
        (token == null || token.isEmpty)) {
      throw RecognitionApiException(
        'Authentication is required for recognition requests.',
        statusCode: 401,
      );
    }

    final encodedBody = jsonEncode(request.toJson());
    Map<String, String> buildHeaders(String? bearerToken) => <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (bearerToken != null) 'Authorization': 'Bearer $bearerToken',
    };

    try {
      var response = await _httpClient
          .post(url, headers: buildHeaders(token), body: encodedBody)
          .timeout(timeout);

      if (response.statusCode == 401 &&
          providedToken == null &&
          tokenRefresher != null) {
        final refreshedToken = (await tokenRefresher!.call())?.trim();
        if (refreshedToken != null && refreshedToken.isNotEmpty) {
          response = await _httpClient
              .post(
                url,
                headers: buildHeaders(refreshedToken),
                body: encodedBody,
              )
              .timeout(timeout);
        }
      }

      if (response.statusCode == 200) {
        final Object? decoded;
        try {
          decoded = jsonDecode(response.body);
        } on FormatException catch (e) {
          _logResponseDiagnostic(
            url: url,
            statusCode: response.statusCode,
            body: response.body,
            reason: 'JSON decode failed: $e',
          );
          throw RecognitionApiException(
            'Recognition backend returned invalid JSON.',
            statusCode: response.statusCode,
          );
        }
        if (decoded is! Map) {
          _logResponseDiagnostic(
            url: url,
            statusCode: response.statusCode,
            body: response.body,
            reason: 'Expected JSON object, got ${decoded.runtimeType}',
          );
          throw RecognitionApiException(
            'Recognition backend returned invalid JSON response.',
            statusCode: response.statusCode,
          );
        }
        try {
          return RecognizeResponse.fromJson(Map<String, Object?>.from(decoded));
        } on Object catch (e) {
          _logResponseDiagnostic(
            url: url,
            statusCode: response.statusCode,
            body: response.body,
            reason: 'Schema parse failed (${e.runtimeType}): $e',
          );
          throw RecognitionApiException(
            'Recognition backend returned invalid JSON schema.',
            statusCode: response.statusCode,
          );
        }
      } else if (response.statusCode == 429) {
        throw RecognitionApiException(
          'Rate limit exceeded. Please try again later.',
          statusCode: 429,
        );
      } else {
        String errorMsg = 'HTTP error ${response.statusCode}';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            if (decoded.containsKey('message')) {
              errorMsg = decoded['message'].toString();
            } else if (decoded.containsKey('detail')) {
              errorMsg = decoded['detail'].toString();
            }
          } else {
            _logResponseDiagnostic(
              url: url,
              statusCode: response.statusCode,
              body: response.body,
              reason: 'Non-object JSON error response',
            );
          }
        } catch (e) {
          _logResponseDiagnostic(
            url: url,
            statusCode: response.statusCode,
            body: response.body,
            reason: 'Non-JSON error response ($e)',
          );
        }
        throw RecognitionApiException(
          errorMsg,
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw RecognitionApiException('Recognition request timed out.');
    } on http.ClientException {
      throw RecognitionApiException('Unable to reach the recognition backend.');
    } on FormatException {
      throw RecognitionApiException(
        'Recognition backend returned invalid JSON.',
      );
    } catch (e) {
      if (e is RecognitionApiException) rethrow;
      throw RecognitionApiException('Failed to connect to proxy server: $e');
    }
  }

  void _logResponseDiagnostic({
    required Uri url,
    required int statusCode,
    required String body,
    required String reason,
  }) {
    const maxSnippetLength = 512;
    final compact = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    final snippet = compact.length <= maxSnippetLength
        ? compact
        : '${compact.substring(0, maxSnippetLength)}...';
    _diagnosticLogger(
      'RecognitionApiClient error [status=$statusCode, url=${url.origin}${url.path}] '
      '$reason | body_snippet=$snippet',
    );
  }

  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
