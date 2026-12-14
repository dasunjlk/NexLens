import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/offer.dart';
import '../models/offer_result.dart';
import '../providers/offer_provider.dart';

class MockOfferSource implements OfferProvider {
  MockOfferSource({AssetBundle? assetBundle})
    : _assetBundle = assetBundle ?? rootBundle;

  static const _fixtureAssetPath =
      'lib/features/product/enrichment/fixtures/mock_offers.json';

  final AssetBundle _assetBundle;

  @override
  Future<OfferResult> fetchOffers(String productIdentifier) async {
    try {
      final decoded = jsonDecode(
        await _assetBundle.loadString(_fixtureAssetPath),
      );
      if (decoded is! List) {
        throw const FormatException('Mock offers fixture must be a JSON list.');
      }

      final offers = <Offer>[];
      for (final entry in decoded) {
        if (entry is! Map<String, dynamic>) {
          throw const FormatException(
            'Each mock offer fixture entry must be a JSON object.',
          );
        }

        final fixtureIdentifier = entry['productIdentifier'];
        if (fixtureIdentifier is! String) {
          throw const FormatException(
            'Each mock offer must have a string productIdentifier.',
          );
        }
        if (fixtureIdentifier == productIdentifier) {
          offers.add(_offerFromJson(entry));
        }
      }

      return OfferResult.successful(offers: offers);
    } on Object catch (error) {
      return OfferResult.unavailable(
        message: 'Failed to load mock offers: $error',
      );
    }
  }
}

Offer _offerFromJson(Map<String, dynamic> json) {
  final price = json['price'];
  final rawSourceIdentifier = json['sourceId'];
  if (price is! num) {
    throw const FormatException('Mock offer price must be numeric.');
  }
  if (rawSourceIdentifier != null && rawSourceIdentifier is! String) {
    throw const FormatException('Mock offer sourceId must be a string.');
  }
  final sourceIdentifier = rawSourceIdentifier is String
      ? rawSourceIdentifier
      : null;

  return Offer(
    storeName: _requiredString(json, 'store'),
    price: price.toDouble(),
    currency: _requiredString(json, 'currency'),
    productUrl: _requiredString(json, 'url'),
    sourceIdentifier: sourceIdentifier,
  );
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Mock offer $key must be a string.');
  }
  return value;
}
