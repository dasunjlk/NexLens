import '../../product/lookup/clients/open_library.dart';
import '../../product/lookup/models/book_info.dart';
import '../interfaces/lookup_provider.dart';
import '../models/lookup_result.dart';
import '../models/lookup_type.dart';

/// Resolves ISBN barcodes through Open Library.
class PublicationLookupProvider implements LookupProvider {
  PublicationLookupProvider({
    OpenLibraryClient? client,
    OpenLibraryClient? openLibraryClient,
  }) : _client = client ?? openLibraryClient ?? OpenLibraryClient();

  final OpenLibraryClient _client;

  @override
  Future<LookupResult?> lookup(String isbn) async {
    final normalizedIsbn = isbn.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (normalizedIsbn.isEmpty) {
      return null;
    }

    final BookInfo? book = await _client.getBookByIsbn(normalizedIsbn);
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
