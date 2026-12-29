import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nexlens/features/product/lookup/clients/open_food_facts.dart';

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
  group('OpenFoodFactsClient', () {
    test('valid barcode response is parsed into FoodProduct', () async {
      final fixture = File(
        'test/features/product/lookup/fixtures/open_food_facts_product.json',
      ).readAsStringSync();
      final fakeHttp = FakeHttpClient(responses: [http.Response(fixture, 200)]);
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
    });

    test('empty barcode returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(responses: [http.Response('{}', 200)]),
      );

      final product = await client.getProductByBarcode('');

      expect(product, isNull);
    });

    test('failed HTTP response returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(responses: [http.Response('{}', 404)]),
      );

      final product = await client.getProductByBarcode('1234567890123');

      expect(product, isNull);
    });

    test('retries once after a request timeout', () async {
      final fakeHttp = FakeHttpClient(
        responses: [http.Response('{"status":1,"product":{}}', 200)],
        timeoutFirstRequest: true,
      );
      final client = OpenFoodFactsClient(
        client: fakeHttp,
        timeout: const Duration(milliseconds: 5),
      );

      final response = await client.getProductResponse('1234567890123');

      expect(response, isNotNull);
      expect(fakeHttp.requestCount, 2);
    });

    test('retries once after HTTP 500', () async {
      final fakeHttp = FakeHttpClient(
        responses: [
          http.Response('{}', 500),
          http.Response('{"status":1,"product":{}}', 200),
        ],
      );
      final client = OpenFoodFactsClient(client: fakeHttp);

      final response = await client.getProductResponse('1234567890123');

      expect(response, isNotNull);
      expect(fakeHttp.requestCount, 2);
    });

    test('does not retry HTTP 404', () async {
      final fakeHttp = FakeHttpClient(responses: [http.Response('{}', 404)]);
      final client = OpenFoodFactsClient(client: fakeHttp);

      final response = await client.getProductResponse('1234567890123');

      expect(response, isNull);
      expect(fakeHttp.requestCount, 1);
    });
  });
}
