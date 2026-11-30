import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book_info.dart';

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

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      return BookInfo.fromJson(decoded);
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }
}
