import '../../../../data/local/app_database.dart';
import '../clients/open_food_facts.dart';
import '../clients/open_library.dart';
import '../models/book_info.dart';
import '../models/food_product.dart';
import '../models/lookup_failure.dart';
import '../services/lookup_service.dart';
import '../utils/cache_policy.dart';

class CachedLookupResult {
  const CachedLookupResult({
    this.data,
    this.failure,
    this.isCached = false,
    this.isStale = false,
    this.fetchedAt,
  });

  final Object? data;
  final LookupFailure? failure;
  final bool isCached;
  final bool isStale;
  final DateTime? fetchedAt;

  bool get isSuccess => data != null && failure == null;
}

class CachedLookupRepository {
  CachedLookupRepository({
    required AppDatabase database,
    LookupService? lookupService,
    OpenFoodFactsClient? openFoodFactsClient,
    OpenLibraryClient? openLibraryClient,
    DateTime Function()? clock,
  }) : _lookupService =
           lookupService ?? LookupService(database: database, clock: clock),
       _openFoodFactsClient = openFoodFactsClient ?? OpenFoodFactsClient(),
       _openLibraryClient = openLibraryClient ?? OpenLibraryClient(),
       _clock = clock ?? DateTime.now;

  static const openFoodFactsProvider = 'open_food_facts';
  static const openLibraryProvider = 'open_library';

  final LookupService _lookupService;
  final OpenFoodFactsClient _openFoodFactsClient;
  final OpenLibraryClient _openLibraryClient;
  final DateTime Function() _clock;

  Future<CachedLookupResult> lookup(String identifier, String provider) async {
    final normalizedIdentifier = identifier.trim();
    if (normalizedIdentifier.isEmpty) {
      return const CachedLookupResult(
        failure: LookupFailure(
          LookupFailureType.cacheMiss,
          message: 'Lookup identifier is empty.',
        ),
      );
    }

    final duration = switch (provider) {
      openFoodFactsProvider => CachePolicy.product,
      openLibraryProvider => CachePolicy.publication,
      _ => null,
    };
    if (duration == null) {
      return CachedLookupResult(
        failure: LookupFailure(
          LookupFailureType.unknown,
          message: 'Unsupported lookup provider: $provider',
        ),
      );
    }

    final CachedLookupResponse? cached;
    try {
      cached = await _lookupService.getCachedResponse(
        cacheKey: normalizedIdentifier,
        provider: provider,
      );
    } on Exception catch (error) {
      return CachedLookupResult(
        failure: LookupFailure(
          LookupFailureType.unknown,
          message: 'Could not read the lookup cache: $error',
        ),
      );
    }
    if (cached != null) {
      final cachedData = _decodeSafely(provider, cached.data);
      if (cachedData != null) {
        return CachedLookupResult(
          data: cachedData,
          isCached: true,
          fetchedAt: cached.expiresAt.subtract(duration),
        );
      }
    }

    try {
      final response = switch (provider) {
        openFoodFactsProvider => await _openFoodFactsClient.getProductResponse(
          normalizedIdentifier,
        ),
        openLibraryProvider => await _openLibraryClient.getBookResponse(
          normalizedIdentifier,
        ),
        _ => null,
      };
      if (response == null) {
        return await _staleOrFailure(
          normalizedIdentifier,
          provider,
          const LookupFailure(
            LookupFailureType.cacheMiss,
            message: 'No matching record was found.',
          ),
        );
      }

      final data = _decodeSafely(provider, response);
      if (data == null) {
        return await _staleOrFailure(
          normalizedIdentifier,
          provider,
          const LookupFailure(
            LookupFailureType.unknown,
            message: 'The API response could not be decoded.',
          ),
        );
      }

      await _lookupService.saveResponse(
        cacheKey: normalizedIdentifier,
        provider: provider,
        response: response,
        duration: duration,
      );
      return CachedLookupResult(data: data, fetchedAt: _clock());
    } on LookupFailure catch (failure) {
      return _staleOrFailure(normalizedIdentifier, provider, failure);
    } on Exception catch (error) {
      return _staleOrFailure(
        normalizedIdentifier,
        provider,
        LookupFailure(LookupFailureType.unknown, message: error.toString()),
      );
    } on TypeError catch (error) {
      return _staleOrFailure(
        normalizedIdentifier,
        provider,
        LookupFailure(LookupFailureType.unknown, message: error.toString()),
      );
    }
  }

  Future<CachedLookupResult> _staleOrFailure(
    String identifier,
    String provider,
    LookupFailure failure,
  ) async {
    final duration = switch (provider) {
      openFoodFactsProvider => CachePolicy.product,
      openLibraryProvider => CachePolicy.publication,
      _ => null,
    };
    try {
      final stale = await _lookupService.getCachedResponse(
        cacheKey: identifier,
        provider: provider,
        includeExpired: true,
      );
      if (stale != null && stale.isExpiredAt(_clock())) {
        final staleData = _decodeSafely(provider, stale.data);
        if (staleData != null) {
          return CachedLookupResult(
            data: staleData,
            failure: failure,
            isCached: true,
            isStale: true,
            fetchedAt: duration == null
                ? null
                : stale.expiresAt.subtract(duration),
          );
        }
      }
    } on Exception catch (error) {
      return CachedLookupResult(
        failure: LookupFailure(
          LookupFailureType.unknown,
          message: 'Lookup failed and stale cache could not be read: $error',
        ),
      );
    }
    return CachedLookupResult(failure: failure);
  }

  Object? _decode(String provider, Map<String, dynamic> response) {
    return switch (provider) {
      openFoodFactsProvider => FoodProduct.fromJson(response),
      openLibraryProvider => BookInfo.fromJson(response),
      _ => null,
    };
  }

  Object? _decodeSafely(String provider, Map<String, dynamic> response) {
    try {
      return _decode(provider, response);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
