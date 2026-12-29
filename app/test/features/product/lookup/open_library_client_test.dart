import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nexlens/features/product/lookup/clients/open_library.dart';

class FakeHttpClient extends http.BaseClient {
  FakeHttpClient({required this.responses, this.timeoutFirstRequest = false});

  final List<http.Response> responses;
  final bool timeoutFirstRequest;
  var requestCount = 0;
  http.BaseRequest? lastRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    final requestIndex = requestCount++;
    if (timeoutFirstRequest && requestIndex == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    final responseIndex = timeoutFirstRequest && requestIndex > 0
        ? requestIndex - 1
        : requestIndex;
    final response = responses[responseIndex];
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
    );
  }
}

void main() {
  group('OpenLibraryClient', () {
    test('valid ISBN response is parsed into BookInfo', () async {
      final fixture = File(
        'test/features/product/lookup/fixtures/open_library_book.json',
      ).readAsStringSync();
      final fakeHttp = FakeHttpClient(responses: [http.Response(fixture, 200)]);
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
        client: FakeHttpClient(responses: [http.Response('{}', 200)]),
      );

      final book = await client.getBookByIsbn('');

      expect(book, isNull);
    });

    test('failed HTTP response returns null', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(responses: [http.Response('{}', 404)]),
      );

      final book = await client.getBookByIsbn('9780547928227');

      expect(book, isNull);
    });

    test('retries once after a request timeout', () async {
      final fakeHttp = FakeHttpClient(
        responses: [http.Response('{"title":"The Hobbit"}', 200)],
        timeoutFirstRequest: true,
      );
      final client = OpenLibraryClient(
        client: fakeHttp,
        timeout: const Duration(milliseconds: 5),
      );

      final response = await client.getBookResponse('9780547928227');

      expect(response, isNotNull);
      expect(fakeHttp.requestCount, 2);
    });

    test('retries once after HTTP 500', () async {
      final fakeHttp = FakeHttpClient(
        responses: [
          http.Response('{}', 500),
          http.Response('{"title":"The Hobbit"}', 200),
        ],
      );
      final client = OpenLibraryClient(client: fakeHttp);

      final response = await client.getBookResponse('9780547928227');

      expect(response, isNotNull);
      expect(fakeHttp.requestCount, 2);
    });

    test('does not retry HTTP 404', () async {
      final fakeHttp = FakeHttpClient(responses: [http.Response('{}', 404)]);
      final client = OpenLibraryClient(client: fakeHttp);

      final response = await client.getBookResponse('9780547928227');

      expect(response, isNull);
      expect(fakeHttp.requestCount, 1);
    });
  });
}
