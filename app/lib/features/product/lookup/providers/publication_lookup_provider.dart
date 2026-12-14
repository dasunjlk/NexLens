import '../clients/open_library.dart';
import '../interfaces/lookup_provider.dart';
import '../models/book_info.dart';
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
  Future<LookupResult?> lookup(String isbn) async {
    final normalizedIsbn = isbn.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (normalizedIsbn.isEmpty) {
      return null;
    }

    final repository = cachedLookupRepository;
    final BookInfo? book;
    if (repository != null) {
      final outcome = await repository.lookup(
        normalizedIsbn,
        CachedLookupRepository.openLibraryProvider,
      );
      final data = outcome.data;
      book = data is BookInfo ? data : null;
    } else {
      book = await _client.getBookByIsbn(normalizedIsbn);
    }
    if (book == null) {
      return null;
    }

    return LookupResult(
      barcode: normalizedIsbn,
      type: LookupType.publication,
      data: book,
      sourceName: 'Open Library',
      sourceUrl: 'https://openlibrary.org/isbn/$normalizedIsbn',
      sourceType: 'database',
    );
  }

  Future<LookupResult?> lookupBarcode(String isbn) => lookup(isbn);
}
