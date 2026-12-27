import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexlens/data/local/app_database.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/domain/pipeline/pipeline_registry.dart';
import 'package:nexlens/features/product/barcode/models/barcode_results.dart';
import 'package:nexlens/features/product/barcode/services/barcode_decoder_service.dart';
import 'package:nexlens/features/product/lookup/clients/open_food_facts.dart';
import 'package:nexlens/features/product/lookup/clients/open_library.dart';
import 'package:nexlens/features/product/lookup/interfaces/lookup_provider.dart';
import 'package:nexlens/features/product/lookup/models/book_info.dart';
import 'package:nexlens/features/product/lookup/models/food_product.dart';
import 'package:nexlens/features/product/lookup/models/lookup_result.dart';
import 'package:nexlens/features/product/lookup/models/lookup_type.dart';
import 'package:nexlens/features/product/lookup/providers/product_lookup_provider.dart';
import 'package:nexlens/features/product/lookup/providers/publication_lookup_provider.dart';
import 'package:nexlens/features/product/lookup/repositories/cached_lookup_repository.dart';
import 'package:nexlens/features/product/lookup/services/lookup_pipeline.dart';

class _RecordingProvider implements LookupProvider {
  _RecordingProvider(this.result);

  final LookupResult? result;
  String? lookedUpBarcode;

  @override
  Future<LookupResult?> lookup(String barcode) async {
    lookedUpBarcode = barcode;
    return result;
  }
}

class _FakeBarcodeDecoderService implements BarcodeDecoderService {
  _FakeBarcodeDecoderService(this.results);

  final List<BarcodeResult> results;

  @override
  BarcodeScanner get scanner => throw UnimplementedError();

  @override
  Future<List<BarcodeResult>> decode(InputImage image) async => results;

  @override
  Future<void> dispose() async {}
}

LookupPipeline _httpBackedPipeline(
  http.Client client, {
  List<BarcodeResult> decoded = const [],
}) {
  return LookupPipeline(
    productProvider: ProductLookupProvider(
      client: OpenFoodFactsClient(client: client),
    ),
    publicationProvider: PublicationLookupProvider(
      client: OpenLibraryClient(client: client),
    ),
    barcodeDecoder: _FakeBarcodeDecoderService(decoded),
  );
}

void main() {
  group('LookupPipeline', () {
    test('routes valid ISBN-13 barcodes to publication lookup', () async {
      final publication = _RecordingProvider(
        LookupResult(
          barcode: '9780547928227',
          type: LookupType.publication,
          data: 'The Hobbit',
          sourceName: 'Open Library',
        ),
      );
      final product = _RecordingProvider(
        LookupResult(
          barcode: '1234567890123',
          type: LookupType.product,
          data: 'Product',
          sourceName: 'Open Food Facts',
        ),
      );
      final pipeline = LookupPipeline(
        productProvider: product,
        publicationProvider: publication,
      );

      final result = await pipeline.lookup('978-0-547-92822-7');

      expect(result?.type, LookupType.publication);
      expect(publication.lookedUpBarcode, '978-0-547-92822-7');
      expect(product.lookedUpBarcode, isNull);
    });

    test('routes ISBN-10 barcodes to publication lookup', () {
      expect(LookupPipeline.isIsbn('0-8044-2957-X'), isTrue);
    });

    test('routes non-ISBN barcodes to product lookup', () async {
      final publication = _RecordingProvider(null);
      final product = _RecordingProvider(
        LookupResult(
          barcode: '1234567890128',
          type: LookupType.product,
          data: 'Product',
          sourceName: 'Open Food Facts',
        ),
      );
      final pipeline = LookupPipeline(
        productProvider: product,
        publicationProvider: publication,
      );

      final result = await pipeline.lookup('1234567890128');

      expect(result?.type, LookupType.product);
      expect(product.lookedUpBarcode, '1234567890128');
      expect(publication.lookedUpBarcode, isNull);
    });

    test('implements CommonPipeline and executes product lookup via PipelineRegistry', () async {
      final productProvider = _RecordingProvider(
        LookupResult(
          barcode: '3017620422003',
          type: LookupType.product,
          data: const FoodProduct(
            name: 'Nutella',
            brand: 'Ferrero',
            ingredients: 'Sugar, Palm Oil, Hazelnuts',
            nutrition: {'energy-kcal_100g': 539},
          ),
          sourceName: 'Open Food Facts',
          sourceUrl: 'https://world.openfoodfacts.org/product/3017620422003',
          sourceType: 'database',
          licence: 'Database ODbL 1.0; contents DBCL 1.0',
        ),
      );
      final pipeline = LookupPipeline(
        productProvider: productProvider,
        publicationProvider: _RecordingProvider(null),
      );
      final registry = PipelineRegistry()..register(pipeline);

      final result = await registry.execute(
        RecognitionDomain.packagedProduct,
        pipeline.metadata.pipelineId,
        PipelineInput(
          imageReference: '/tmp/nutella.jpg',
          context: ContextEnvelope(metadata: {'barcode': '3017620422003'}),
        ),
      );

      expect(result.unresolved, isFalse);
      expect(result.domain, RecognitionDomain.packagedProduct);
      expect(result.entity, 'Nutella');
      expect(result.tierUsed, 'open_food_facts_barcode');
      expect(result.dataSource?.sourceName, 'Open Food Facts');
      expect(result.payload['nutrition'], {'energy-kcal_100g': 539});
    });

    test('decodes barcode from image via BarcodeDecoderService and resolves publication', () async {
      final publicationProvider = _RecordingProvider(
        LookupResult(
          barcode: '9780547928227',
          type: LookupType.publication,
          data: const BookInfo(
            title: 'The Hobbit',
            authors: ['J.R.R. Tolkien'],
            publisher: 'Houghton Mifflin',
            publishDate: '2012',
          ),
          sourceName: 'Open Library',
          sourceUrl: 'https://openlibrary.org/isbn/9780547928227',
          sourceType: 'database',
        ),
      );
      final pipeline = LookupPipeline(
        productProvider: _RecordingProvider(null),
        publicationProvider: publicationProvider,
        barcodeDecoder: _FakeBarcodeDecoderService([
          BarcodeResult(value: '9780547928227', format: 'ean13', isValid: true),
        ]),
      );

      final result = await pipeline.recognize(
        PipelineInput(imageReference: '/tmp/book_back.jpg'),
      );

      expect(result.unresolved, isFalse);
      expect(result.domain, RecognitionDomain.packagedProduct);
      expect(result.entity, 'The Hobbit');
      expect(result.tierUsed, 'open_library_isbn');
      expect(result.dataSource?.sourceName, 'Open Library');
      expect(result.payload['lookup_type'], 'publication');
      expect(result.payload['authors'], ['J.R.R. Tolkien']);
    });

    test('invalid checksum barcode does not make an HTTP request', () async {
      var requests = 0;
      final pipeline = _httpBackedPipeline(
        MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
        decoded: [
          BarcodeResult(
            value: '3017620422004',
            format: 'ean13',
            isValid: false,
          ),
        ],
      );

      final result = await pipeline.recognize(
        PipelineInput(imageReference: '/tmp/invalid_barcode.jpg'),
      );

      expect(result.unresolved, isTrue);
      expect(result.payload['reason'], 'invalid_checksum');
      expect(result.warnings.single, contains('retake'));
      expect(requests, 0);
    });

    test('OCR text alone is not treated as a barcode', () async {
      var requests = 0;
      final pipeline = _httpBackedPipeline(
        MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
      );

      final result = await pipeline.recognize(
        PipelineInput(
          imageReference: '/tmp/ingredients.jpg',
          context: ContextEnvelope(textContext: 'Ingredients: Water, Sugar'),
        ),
      );

      expect(result.unresolved, isTrue);
      expect(result.payload['reason'], 'no_barcode_found');
      expect(result.entity, isNull);
      expect(requests, 0);
    });

    test('valid barcode makes exactly one HTTP request and resolves', () async {
      var requests = 0;
      final pipeline = _httpBackedPipeline(
        MockClient((_) async {
          requests++;
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {'product_name': 'Nutella'},
            }),
            200,
          );
        }),
        decoded: [
          BarcodeResult(value: '3017620422003', format: 'ean13', isValid: true),
        ],
      );

      final result = await pipeline.recognize(
        PipelineInput(imageReference: '/tmp/nutella.jpg'),
      );

      expect(result.unresolved, isFalse);
      expect(result.entity, 'Nutella');
      expect(requests, 1);
    });

    test(
      'selects the valid barcode when multiple barcodes are decoded',
      () async {
        final requestedUris = <Uri>[];
        final pipeline = _httpBackedPipeline(
          MockClient((request) async {
            requestedUris.add(request.url);
            return http.Response(
              jsonEncode({
                'status': 1,
                'product': {'product_name': 'Nutella'},
              }),
              200,
            );
          }),
          decoded: [
            BarcodeResult(
              value: '3017620422004',
              format: 'ean13',
              isValid: false,
            ),
            BarcodeResult(
              value: '3017620422003',
              format: 'ean13',
              isValid: true,
            ),
          ],
        );

        final result = await pipeline.recognize(
          PipelineInput(imageReference: '/tmp/multiple_barcodes.jpg'),
        );

        expect(result.unresolved, isFalse);
        expect(requestedUris, hasLength(1));
        expect(requestedUris.single.path, contains('3017620422003'));
      },
    );

    test(
      'all invalid decoded barcodes return invalid_checksum without HTTP',
      () async {
        var requests = 0;
        final pipeline = _httpBackedPipeline(
          MockClient((_) async {
            requests++;
            return http.Response('{}', 200);
          }),
          decoded: [
            BarcodeResult(
              value: '3017620422004',
              format: 'ean13',
              isValid: false,
            ),
            BarcodeResult(
              value: '4006381333932',
              format: 'ean13',
              isValid: false,
            ),
          ],
        );

        final result = await pipeline.recognize(
          PipelineInput(imageReference: '/tmp/invalid_barcodes.jpg'),
        );

        expect(result.unresolved, isTrue);
        expect(result.payload['reason'], 'invalid_checksum');
        expect(requests, 0);
      },
    );

    test('metadata barcodes require an explicit valid flag', () async {
      var requests = 0;
      final pipeline = _httpBackedPipeline(
        MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
      );

      final result = await pipeline.recognize(
        PipelineInput(
          imageReference: '/tmp/metadata_barcode.jpg',
          context: ContextEnvelope(
            metadata: {
              'barcodes': [
                {'value': '3017620422003', 'is_valid': false},
              ],
            },
          ),
        ),
      );

      expect(result.unresolved, isTrue);
      expect(result.payload['reason'], 'invalid_checksum');
      expect(requests, 0);
    });

    test(
      'returns unresolved when no barcode is present or lookup returns null',
      () async {
        final pipeline = LookupPipeline(
          productProvider: _RecordingProvider(null),
          publicationProvider: _RecordingProvider(null),
          barcodeDecoder: _FakeBarcodeDecoderService(const []),
        );

        final missing = await pipeline.recognize(
          PipelineInput(imageReference: '/tmp/empty.jpg'),
        );
        expect(missing.unresolved, isTrue);
        expect(missing.domain, isNull);

        final unknown = await pipeline.recognize(
          PipelineInput(
            imageReference: '/tmp/unknown.jpg',
            context: ContextEnvelope(metadata: {'barcode': '1234567890128'}),
          ),
        );
        expect(unknown.unresolved, isTrue);
        expect(unknown.entity, '1234567890128');
      },
    );
  });

  group('Lookup providers', () {
    test(
      'ProductLookupProvider maps Open Food Facts response and attribution',
      () async {
        final mockClient = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'product_name': 'Oat Milk',
                'brands': 'Oatly',
                'ingredients_text': 'Water, Oats',
                'nutriments': {'sugars_100g': 4.1},
              },
            }),
            200,
          ),
        );
        final provider = ProductLookupProvider(
          client: OpenFoodFactsClient(client: mockClient),
        );

        final result = await provider.lookup(' 7394376616013 ');

        expect(result, isNotNull);
        expect(result!.type, LookupType.product);
        expect(result.sourceName, 'Open Food Facts');
        expect(
          result.sourceUrl,
          'https://world.openfoodfacts.org/product/7394376616013',
        );
        final product = result.data as FoodProduct;
        expect(product.name, 'Oat Milk');
        expect(product.nutrition?['sugars_100g'], 4.1);
      },
    );

    test(
      'PublicationLookupProvider maps Open Library response and attribution',
      () async {
        final mockClient = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'title': 'Clean Architecture',
              'authors': [
                {'name': 'Robert C. Martin'},
              ],
              'publishers': ['Prentice Hall'],
              'publish_date': '2017',
            }),
            200,
          ),
        );
        final provider = PublicationLookupProvider(
          client: OpenLibraryClient(client: mockClient),
        );

        final result = await provider.lookup('978-0-13-449416-6');

        expect(result, isNotNull);
        expect(result!.type, LookupType.publication);
        expect(result.barcode, '9780134494166');
        expect(result.sourceName, 'Open Library');
        expect(result.sourceUrl, 'https://openlibrary.org/isbn/9780134494166');
        final book = result.data as BookInfo;
        expect(book.title, 'Clean Architecture');
        expect(book.authors, ['Robert C. Martin']);
      },
    );
  });

  group('LookupPipeline cache integration', () {
    const barcode = '1234567890128';
    const cachedResponse = {
      'status': 1,
      'product': {'product_name': 'Cached Product'},
    };
    const freshResponse = {
      'status': 1,
      'product': {'product_name': 'Fresh Product'},
    };

    late AppDatabase database;

    setUp(() {
      database = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await database.close();
    });

    LookupPipeline createPipeline(http.Client client) {
      return LookupPipeline(
        cachedLookupRepository: CachedLookupRepository(
          database: database,
          openFoodFactsClient: OpenFoodFactsClient(client: client),
        ),
      );
    }

    Future<void> cacheResponse(
      Map<String, Object?> response, {
      required DateTime expiresAt,
    }) async {
      await database.saveApiCache(
        ApiCachesCompanion.insert(
          cacheKey: barcode,
          provider: CachedLookupRepository.openFoodFactsProvider,
          responseJson: jsonEncode(response),
          expiresAt: expiresAt,
        ),
      );
    }

    test('valid cache returns without calling the API', () async {
      await cacheResponse(
        cachedResponse,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      );
      var requests = 0;
      final pipeline = createPipeline(
        MockClient((_) async {
          requests++;
          return http.Response('{}', 500);
        }),
      );

      final result = await pipeline.lookup(barcode);

      expect((result?.data as FoodProduct?)?.name, 'Cached Product');
      expect(requests, 0);
    });

    test('missing cache calls the API', () async {
      var requests = 0;
      final pipeline = createPipeline(
        MockClient((_) async {
          requests++;
          return http.Response(jsonEncode(freshResponse), 200);
        }),
      );

      final result = await pipeline.lookup(barcode);

      expect((result?.data as FoodProduct?)?.name, 'Fresh Product');
      expect(requests, 1);
    });

    test('successful API response updates the cache', () async {
      final pipeline = createPipeline(
        MockClient((_) async => http.Response(jsonEncode(freshResponse), 200)),
      );

      await pipeline.lookup(barcode);

      final cache = await database.getApiCache(
        barcode,
        provider: CachedLookupRepository.openFoodFactsProvider,
      );
      expect(cache, isNotNull);
      expect(jsonDecode(cache!.responseJson), freshResponse);
    });

    test('API failure returns stale cache', () async {
      await cacheResponse(
        cachedResponse,
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      final pipeline = createPipeline(
        MockClient((_) async => http.Response('{}', 503)),
      );

      final result = await pipeline.lookup(barcode);

      expect((result?.data as FoodProduct?)?.name, 'Cached Product');
    });
  });
}
