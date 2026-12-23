import 'dart:convert';

import '../../../../data/local/app_database.dart';

class CachedLookupResponse {
  const CachedLookupResponse({required this.data, required this.expiresAt});

  final Map<String, dynamic> data;
  final DateTime expiresAt;

  bool isExpiredAt(DateTime time) => !expiresAt.isAfter(time);
}

class LookupService {
  LookupService({required this.database, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase database;
  final DateTime Function() _clock;

  Future<CachedLookupResponse?> getCachedResponse({
    required String cacheKey,
    required String provider,
    bool includeExpired = false,
  }) async {
    final cache = await database.getApiCache(cacheKey, provider: provider);
    if (cache == null || cache.provider != provider) {
      return null;
    }

    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(cache.responseJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Cached API response must be a JSON object.',
        );
      }
      data = decoded;
    } on FormatException {
      await (database.delete(database.apiCaches)..where(
            (row) => row.cacheKey.equals(
              AppDatabase.scopedApiCacheKey(provider, cacheKey),
            ),
          ))
          .go();
      return null;
    }

    final response = CachedLookupResponse(
      data: data,
      expiresAt: cache.expiresAt,
    );
    if (!includeExpired && response.isExpiredAt(_clock())) {
      return null;
    }
    return response;
  }

  Future<int> saveResponse({
    required String cacheKey,
    required String provider,
    required Map<String, dynamic> response,
    required Duration duration,
  }) {
    return database.saveApiCache(
      ApiCachesCompanion.insert(
        cacheKey: cacheKey,
        provider: provider,
        responseJson: jsonEncode(response),
        expiresAt: _clock().add(duration),
      ),
    );
  }

  Future<int> deleteExpiredCaches() => database.deleteExpiredCaches();
}
