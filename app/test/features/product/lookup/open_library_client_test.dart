import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/features/product/lookup/clients/open_library.dart';
import 'package:nexlens/features/product/lookup/models/lookup_failure.dart';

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
    final serverErrorFixture = File(
      'test/features/product/lookup/fixtures/server_error_response.json',
    ).readAsStringSync();
    final malformedFixture = File(
      'test/features/product/lookup/fixtures/malformed_response.txt',
    ).readAsStringSync();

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
      expect(book.publisher, 'Allen & Unwin');
      expect(book.coverUrl, 'https://covers.openlibrary.org/b/id/12345-L.jpg');
    });

    test('HTTP 404 response returns null', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(statusCode: 404, body: '{}'),
      );

      expect(await client.getBookByIsbn('9780547928227'), isNull);
    });

    test('HTTP 500 response is reported as a server error', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(statusCode: 500, body: serverErrorFixture),
      );

      await expectLater(
        client.getBookResponse('9780547928227'),
        throwsA(
          isA<LookupFailure>()
              .having(
                (failure) => failure.type,
                'type',
                LookupFailureType.serverError,
              )
              .having((failure) => failure.statusCode, 'statusCode', 500),
        ),
      );
    });

    test('timeout is reported as a timeout failure', () async {
      final client = OpenLibraryClient(
        client: MockClient((_) async => throw TimeoutException('timed out')),
      );

      await expectLater(
        client.getBookResponse('9780547928227'),
        throwsA(
          isA<LookupFailure>().having(
            (failure) => failure.type,
            'type',
            LookupFailureType.timeout,
          ),
        ),
      );
    });

    test('malformed JSON response is rejected', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(statusCode: 200, body: malformedFixture),
      );

      await expectLater(
        client.getBookResponse('9780547928227'),
        throwsA(
          isA<LookupFailure>().having(
            (failure) => failure.type,
            'type',
            LookupFailureType.unknown,
          ),
        ),
      );
    });

    test('empty ISBN returns null', () async {
      final client = OpenLibraryClient(
        client: FakeHttpClient(statusCode: 200, body: '{}'),
      );

      final book = await client.getBookByIsbn('');

      expect(book, isNull);
    });
  });
}
