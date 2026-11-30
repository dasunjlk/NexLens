import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nexlens/features/product/lookup/clients/open_library.dart';

class FakeHttpClient extends http.BaseClient {
  FakeHttpClient({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
  http.BaseRequest? lastRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      statusCode,
    );
  }
}

void main() {
  group('OpenLibraryClient', () {
    test('valid ISBN response is parsed into BookInfo', () async {
      final fixture = File(
        'test/features/product/lookup/fixtures/open_library_book.json',
      ).readAsStringSync();
      final fakeHttp = FakeHttpClient(statusCode: 200, body: fixture);
      final client = OpenLibraryClient(client: fakeHttp);

      final book = await client.getBookByIsbn('9780547928227');

      expect(
        fakeHttp.lastRequest?.headers['User-Agent'],
        OpenLibraryClient.defaultUserAgent,
      );

      expect(book, isNotNull);
      expect(book!.title, 'The Hobbit');
      expect(book.publishDate, '1937');
      expect(book.authors, ['J. R. R. Tolkien']);
    });

    test('empty ISBN returns null', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(statusCode: 200, body: '{}'),
      );

      final book = await client.getBookByIsbn('');

      expect(book, isNull);
    });

    test('failed HTTP response returns null', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(statusCode: 404, body: '{}'),
      );

      final book = await client.getBookByIsbn('9780547928227');

      expect(book, isNull);
    });
  });
}
