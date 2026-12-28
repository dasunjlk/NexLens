import '../clients/open_library.dart';
import '../interfaces/lookup_provider.dart';
import '../models/book_info.dart';
import '../models/lookup_failure.dart';
import '../models/lookup_outcome.dart';
import '../models/lookup_result.dart';
import '../models/lookup_type.dart';
import '../repositories/cached_lookup_repository.dart';

/// Resolves ISBN barcodes through Open Library.
class PublicationLookupProvider implements LookupProvider {
  PublicationLookupProvider({
    OpenLibraryClient? client,
    OpenLibraryClient? openLibraryClient,
    this.cachedLookupRepository,
  }) : _client = client ?? openLibraryClient ?? OpenLibraryClient();

  final OpenLibraryClient _client;
  final CachedLookupRepository? cachedLookupRepository;

  @override
  Future<LookupOutcome> lookup(String isbn) async {
    final normalizedIsbn = isbn.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (normalizedIsbn.isEmpty) {
      return const LookupOutcome(
        failure: LookupFailure(
          LookupFailureType.cacheMiss,
          message: 'Lookup ISBN is empty.',
        ),
      );
    }

    final repository = cachedLookupRepository;
    final BookInfo? book;
    final LookupFailure? failure;
    final bool isCached;
    final bool isStale;
    final DateTime? fetchedAt;
    if (repository != null) {
      final outcome = await repository.lookup(
        normalizedIsbn,
        CachedLookupRepository.openLibraryProvider,
      );
      final data = outcome.data;
      book = data is BookInfo ? data : null;
      failure =
          outcome.failure ??
          (data == null
              ? const LookupFailure(
                  LookupFailureType.unknown,
                  message:
                      'The cached publication response could not be decoded.',
                )
              : null);
      isCached = outcome.isCached;
      isStale = outcome.isStale;
      fetchedAt = outcome.fetchedAt;
    } else {
      try {
        final response = await _client.getBookResponse(normalizedIsbn);
        if (response == null) {
          return const LookupOutcome(
            failure: LookupFailure(
              LookupFailureType.cacheMiss,
              message: 'No matching publication was found.',
            ),
          );
        }
        book = BookInfo.fromJson(response);
        failure = null;
        isCached = false;
        isStale = false;
        fetchedAt = DateTime.now();
      } on LookupFailure catch (error) {
        return LookupOutcome(failure: error);
      } on FormatException catch (error) {
        return LookupOutcome(
          failure: LookupFailure(
            LookupFailureType.unknown,
            message: error.message,
          ),
        );
      } on TypeError catch (error) {
        return LookupOutcome(
          failure: LookupFailure(
            LookupFailureType.unknown,
            message: error.toString(),
          ),
        );
      }
    }
    if (book == null) {
      return LookupOutcome(
        failure:
            failure ??
            const LookupFailure(
              LookupFailureType.unknown,
              message: 'The publication response could not be decoded.',
            ),
        isCached: isCached,
        isStale: isStale,
        fetchedAt: fetchedAt,
      );
    }

    return LookupOutcome(
      data: LookupResult(
        barcode: normalizedIsbn,
        type: LookupType.publication,
        data: book,
        sourceName: 'Open Library',
        sourceUrl: 'https://openlibrary.org/isbn/$normalizedIsbn',
        sourceType: 'database',
      ),
      failure: failure,
      isCached: isCached,
      isStale: isStale,
      fetchedAt: fetchedAt,
    );
  }

  Future<LookupOutcome> lookupBarcode(String isbn) => lookup(isbn);
}
