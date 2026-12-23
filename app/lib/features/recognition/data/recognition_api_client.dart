import 'dart:async';
import 'dart:convert';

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
    final rawAction = json['action'] as String?;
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

    final routerOutput = RouterOutput.fromJson(
      json['router_output'] as Map<String, Object?>,
    );

    final rawPromptCandidates = json['prompt_candidates'] as List<dynamic>?;
    final promptCandidates = rawPromptCandidates == null
        ? <RouterCandidate>[]
        : rawPromptCandidates
              .map((e) => RouterCandidate.fromJson(e as Map<String, Object?>))
              .toList();

    final rawResults = json['results'] as Map<String, dynamic>?;
    final results = <String, UnifiedResult>{};
    if (rawResults != null) {
      for (final entry in rawResults.entries) {
        results[entry.key] = UnifiedResult.fromJson(
          entry.value as Map<String, Object?>,
        );
      }
    }

    final rawErrors = json['errors'] as Map<String, dynamic>?;
    final errors = <String, String>{};
    if (rawErrors != null) {
      for (final entry in rawErrors.entries) {
        errors[entry.key] = entry.value.toString();
      }
    }

    return RecognizeResponse(
      action: action,
      routerOutput: routerOutput,
      promptCandidates: promptCandidates,
      generalDescriptionFallback:
          json['general_description_fallback'] as bool? ?? true,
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

class RecognitionApiClient {
  final Uri baseUri;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final AccessTokenProvider? accessTokenProvider;
  final AccessTokenProvider? tokenRefresher;
  final Duration timeout;

  RecognitionApiClient({
    String baseUrl = 'http://localhost:8000',
    http.Client? httpClient,
    this.accessTokenProvider,
    this.tokenRefresher,
    this.timeout = const Duration(seconds: 30),
  }) : baseUri = Uri.parse(baseUrl),
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null {
    if ((baseUri.scheme != 'https' && baseUri.scheme != 'http') ||
        !baseUri.hasAuthority) {
      throw ArgumentError.value(baseUri, 'baseUrl', 'Must be an absolute URI');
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
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, Object?>) {
          throw RecognitionApiException(
            'Recognition backend returned an invalid response.',
          );
        }
        return RecognizeResponse.fromJson(decoded);
      } else if (response.statusCode == 429) {
        throw RecognitionApiException(
          'Rate limit exceeded. Please try again later.',
          statusCode: 429,
        );
      } else {
        String errorMsg = 'HTTP error ${response.statusCode}';
        try {
          final decoded = jsonDecode(response.body) as Map<String, dynamic>;
          if (decoded.containsKey('message')) {
            errorMsg = decoded['message'].toString();
          } else if (decoded.containsKey('detail')) {
            errorMsg = decoded['detail'].toString();
          }
        } catch (_) {}
        throw RecognitionApiException(
          errorMsg,
          statusCode: response.statusCode,
        );
      }
    } on TimeoutException {
      throw RecognitionApiException('Recognition request timed out.');
    } on http.ClientException {
      throw RecognitionApiException('Unable to reach the recognition backend.');
    } on FormatException catch (e) {
      throw RecognitionApiException(
        'Recognition backend returned invalid JSON: $e',
      );
    } catch (e) {
      if (e is RecognitionApiException) rethrow;
      throw RecognitionApiException('Failed to connect to proxy server: $e');
    }
  }

  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
