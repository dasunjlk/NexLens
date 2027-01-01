import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/features/product/lookup/clients/open_food_facts.dart';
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
  group('OpenFoodFactsClient', () {
    final notFoundFixture = File(
      'test/features/product/lookup/fixtures/open_food_facts_not_found.json',
    ).readAsStringSync();
    final emptyFixture = File(
      'test/features/product/lookup/fixtures/empty_response.json',
    ).readAsStringSync();
    final malformedFixture = File(
      'test/features/product/lookup/fixtures/malformed_response.txt',
    ).readAsStringSync();
    final serverErrorFixture = File(
      'test/features/product/lookup/fixtures/server_error_response.json',
    ).readAsStringSync();

    test('valid barcode response is parsed into FoodProduct', () async {
      final fixture = File(
        'test/features/product/lookup/fixtures/open_food_facts_product.json',
      ).readAsStringSync();
      final fakeHttp = FakeHttpClient(statusCode: 200, body: fixture);
      final client = OpenFoodFactsClient(client: fakeHttp);

      final product = await client.getProductByBarcode('1234567890123');

      expect(
        fakeHttp.lastRequest?.headers['User-Agent'],
        OpenFoodFactsClient.defaultUserAgent,
      );

      expect(product, isNotNull);
      expect(product!.name, 'Peanut Butter Crunchy');
      expect(product.brand, 'Example Foods');
      expect(
        product.imageUrl,
        'https://images.openfoodfacts.org/images/products/123/456/789/0123/front_en.400.jpg',
      );
      expect(product.ingredients, 'Peanuts, palm oil, salt');
      expect(product.nutrition?['sugars_100g'], 2.3);
    });

    test('product-not-found response returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 200, body: notFoundFixture),
      );

      expect(await client.getProductByBarcode('1234567890123'), isNull);
    });

    test('empty object response is rejected as malformed', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 200, body: emptyFixture),
      );

      await expectLater(
        client.getProductResponse('1234567890123'),
        throwsA(
          isA<LookupFailure>().having(
            (failure) => failure.type,
            'type',
            LookupFailureType.unknown,
          ),
        ),
      );
    });

    test('malformed JSON response is rejected', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 200, body: malformedFixture),
      );

      await expectLater(
        client.getProductResponse('1234567890123'),
        throwsA(
          isA<LookupFailure>().having(
            (failure) => failure.type,
            'type',
            LookupFailureType.unknown,
          ),
        ),
      );
    });

    test('empty barcode returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 200, body: '{}'),
      );

      final product = await client.getProductByBarcode('');

      expect(product, isNull);
    });

    test('HTTP 404 response returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 404, body: '{}'),
      );

      final product = await client.getProductByBarcode('1234567890123');

      expect(product, isNull);
    });

    test('HTTP 500 response is reported as a server error', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 500, body: serverErrorFixture),
      );

      await expectLater(
        client.getProductResponse('1234567890123'),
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
      final client = OpenFoodFactsClient(
        client: MockClient((_) async => throw TimeoutException('timed out')),
      );

      await expectLater(
        client.getProductResponse('1234567890123'),
        throwsA(
          isA<LookupFailure>().having(
            (failure) => failure.type,
            'type',
            LookupFailureType.timeout,
          ),
        ),
      );
    });
  });
}
