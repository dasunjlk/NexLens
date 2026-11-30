import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/food_product.dart';

class OpenFoodFactsClient {
  OpenFoodFactsClient({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<FoodProduct?> getProductByBarcode(String barcode) async {
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) {
      return null;
    }

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$normalizedBarcode.json',
    );

    try {
      final response = await _client.get(
        uri,
        headers: const {'Accept': 'application/json'},
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final status = decoded['status'];
      final product = decoded['product'];
      if (status != 1 || product is! Map<String, dynamic>) {
        return null;
      }

      return FoodProduct.fromJson(decoded);
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }
}
