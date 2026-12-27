import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Supplies the current authenticated user's backend access token.
typedef AccessTokenProvider = FutureOr<String?> Function();

/// Calls NexLens' authenticated Gemini proxy endpoint.
class GeminiApiClient {
  /// Creates a proxy client without embedding Gemini credentials in the app.
  GeminiApiClient({
    required Uri baseUri,
    required this.accessTokenProvider,
    this.tokenRefresher,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
  }) : _baseUri = baseUri,
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null {
    if ((baseUri.scheme != 'https' && baseUri.scheme != 'http') ||
        !baseUri.hasAuthority) {
      throw ArgumentError.value(
        baseUri,
        'baseUri',
        'Must be an absolute HTTP or HTTPS URI',
      );
    }
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout', 'Must be positive');
    }
  }

  static const _generatePath = '/v1/gemini/generate';

  final Uri _baseUri;
  final http.Client _httpClient;
  final bool _ownsHttpClient;

  /// Supplies the current authenticated user's backend access token.
  final AccessTokenProvider accessTokenProvider;

  /// Refreshes and returns a new access token after an HTTP 401 response.
  final AccessTokenProvider? tokenRefresher;

  /// Request timeout for the backend call.
  final Duration timeout;

  /// Generates text using the backend's existing Gemini integration.
  Future<String> generate({
    required String prompt,
    String? systemInstruction,
  }) async {
    if (prompt.trim().isEmpty) {
      throw ArgumentError.value(prompt, 'prompt', 'Must not be empty');
    }

    final token = (await accessTokenProvider())?.trim();
    if (token == null || token.isEmpty) {
      throw const GeminiApiException(
        message: 'Authentication is required for Gemini requests.',
        statusCode: 401,
      );
    }

    final body = <String, Object?>{'prompt': prompt};
    if (systemInstruction != null && systemInstruction.trim().isNotEmpty) {
      body['system_instruction'] = systemInstruction;
    }

    final encodedBody = jsonEncode(body);
    Map<String, String> buildHeaders(String bearerToken) => {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $bearerToken',
    };

    http.Response response;
    try {
      response = await _httpClient
          .post(
            _baseUri.resolve(_generatePath),
            headers: buildHeaders(token),
            body: encodedBody,
          )
          .timeout(timeout);

      if (response.statusCode == 401 && tokenRefresher != null) {
        final refreshedToken = (await tokenRefresher!())?.trim();
        if (refreshedToken != null && refreshedToken.isNotEmpty) {
          response = await _httpClient
              .post(
                _baseUri.resolve(_generatePath),
                headers: buildHeaders(refreshedToken),
                body: encodedBody,
              )
              .timeout(timeout);
        }
      }
    } on TimeoutException {
      throw const GeminiApiException(message: 'Gemini request timed out.');
    } on http.ClientException {
      throw const GeminiApiException(
        message: 'Unable to reach the Gemini backend.',
      );
    }

    final decoded = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GeminiApiException(
        message: _errorMessage(decoded),
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['text'] is! String) {
      throw const GeminiApiException(
        message: 'Gemini backend returned an invalid response.',
      );
    }

    final text = (decoded['text'] as String).trim();
    if (text.isEmpty) {
      throw const GeminiApiException(
        message: 'Gemini backend returned empty text.',
      );
    }
    return text;
  }

  /// Releases the HTTP client when this instance created it.
  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }

  Object? _decodeJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  String _errorMessage(Object? responseBody) {
    if (responseBody is Map<String, dynamic>) {
      final message = responseBody['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
      final detail = responseBody['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
    }
    return 'Gemini backend request failed.';
  }
}

/// An error returned while communicating with the Gemini backend proxy.
class GeminiApiException implements Exception {
  /// Creates an API error with a safe message and optional HTTP status.
  const GeminiApiException({required this.message, this.statusCode});

  /// A safe description of the failure.
  final String message;

  /// HTTP status code when the backend returned a non-success response.
  final int? statusCode;

  @override
  String toString() =>
      'GeminiApiException${statusCode == null ? '' : ' ($statusCode)'}: $message';
}
