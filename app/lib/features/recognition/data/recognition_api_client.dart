import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/pipeline/contracts.dart';
import '../../router/uncertainty_policy.dart';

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

  factory RecognizeResponse.fromJson(Map<String, Object?> json) {
    final rawAction = json['action'] as String?;
    RoutingAction action = RoutingAction.autoDispatch;
    for (final candidate in RoutingAction.values) {
      if (candidate.wireValue == rawAction) {
        action = candidate;
        break;
      }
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
  final String baseUrl;
  final http.Client _httpClient;

  RecognitionApiClient({
    this.baseUrl = 'http://10.0.2.2:8000',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  Future<RecognizeResponse> recognize(
    RecognizeRequest request, {
    String? authToken,
  }) async {
    final url = Uri.parse('$baseUrl/v1/recognize');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (authToken != null) 'Authorization': 'Bearer $authToken',
    };

    try {
      final response = await _httpClient.post(
        url,
        headers: headers,
        body: jsonEncode(request.toJson()),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, Object?>;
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
    } catch (e) {
      if (e is RecognitionApiException) rethrow;
      throw RecognitionApiException('Failed to connect to proxy server: $e');
    }
  }
}
