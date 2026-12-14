import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/book_info.dart';
import '../models/lookup_failure.dart';

class OpenLibraryClient {
  static const defaultUserAgent =
      'NexLens/1.0 (https://github.com/dasunjlk/NexLens)';
  static const defaultTimeout = Duration(seconds: 10);

  OpenLibraryClient({
    http.Client? client,
    this.userAgent = defaultUserAgent,
    this.timeout = defaultTimeout,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String userAgent;
  final Duration timeout;

  Future<BookInfo?> getBookByIsbn(String isbn) async {
    try {
      final response = await getBookResponse(isbn);
      return response == null ? null : BookInfo.fromJson(response);
    } on LookupFailure {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getBookResponse(String isbn) async {
    final normalizedIsbn = isbn.trim();
    if (normalizedIsbn.isEmpty) {
      return null;
    }

    final uri = Uri.https('openlibrary.org', '/isbn/$normalizedIsbn.json');

    try {
      final response = await _client
          .get(
            uri,
            headers: {'Accept': 'application/json', 'User-Agent': userAgent},
          )
          .timeout(timeout);
      if (response.statusCode == 429) {
        throw LookupFailure(
          LookupFailureType.rateLimited,
          statusCode: response.statusCode,
        );
      }
      if (response.statusCode >= 500) {
        throw LookupFailure(
          LookupFailureType.serverError,
          statusCode: response.statusCode,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const LookupFailure(
          LookupFailureType.unknown,
          message: 'Open Library returned a non-object response.',
        );
      }
      return decoded;
    } on LookupFailure {
      rethrow;
    } on SocketException catch (error) {
      throw LookupFailure(LookupFailureType.offline, message: error.message);
    } on http.ClientException catch (error) {
      throw LookupFailure(LookupFailureType.offline, message: error.message);
    } on TimeoutException {
      throw const LookupFailure(LookupFailureType.timeout);
    } on FormatException catch (error) {
      throw LookupFailure(LookupFailureType.unknown, message: error.message);
    } on TypeError catch (error) {
      throw LookupFailure(LookupFailureType.unknown, message: error.toString());
    } on Exception catch (error) {
      throw LookupFailure(LookupFailureType.unknown, message: error.toString());
    }
  }
}
