import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nexlens/features/product/lookup/clients/open_food_facts.dart';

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
    });

    test('empty barcode returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 200, body: '{}'),
      );

      final product = await client.getProductByBarcode('');

      expect(product, isNull);
    });

    test('failed HTTP response returns null', () async {
      final client = OpenFoodFactsClient(
        client: FakeHttpClient(statusCode: 404, body: '{}'),
      );

      final product = await client.getProductByBarcode('1234567890123');

      expect(product, isNull);
    });
  });
}
