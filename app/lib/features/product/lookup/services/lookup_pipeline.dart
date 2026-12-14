import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../../../domain/pipeline/contracts.dart';
import '../../../../domain/pipeline/pipeline.dart';
import '../../barcode/services/barcode_decoder_service.dart';
import '../../barcode/validators/checksum_validator.dart';
import '../interfaces/lookup_provider.dart';
import '../models/book_info.dart';
import '../models/food_product.dart';
import '../models/lookup_result.dart';
import '../models/lookup_type.dart';
import '../providers/product_lookup_provider.dart';
import '../providers/publication_lookup_provider.dart';
import '../repositories/cached_lookup_repository.dart';

CachedLookupRepository _requireCachedLookupRepository(
  CachedLookupRepository? repository,
) {
  if (repository == null) {
    throw ArgumentError(
      'cachedLookupRepository is required when using default lookup providers.',
    );
  }
  return repository;
}

/// Routes a barcode to the product or publication lookup provider and exposes
/// the [CommonPipeline] interface for [PipelineRegistry] integration (T014, T026).
class LookupPipeline implements CommonPipeline {
  LookupPipeline({
    LookupProvider? productProvider,
    LookupProvider? publicationProvider,
    LookupProvider? productLookupProvider,
    LookupProvider? publicationLookupProvider,
    CachedLookupRepository? cachedLookupRepository,
    this.barcodeDecoder,
    String pipelineId = 'product_publication_pipeline',
    String version = '0.1.0',
  }) : productProvider =
           productProvider ??
           productLookupProvider ??
           ProductLookupProvider(
             cachedLookupRepository: _requireCachedLookupRepository(
               cachedLookupRepository,
             ),
           ),
       publicationProvider =
           publicationProvider ??
           publicationLookupProvider ??
           PublicationLookupProvider(
             cachedLookupRepository: _requireCachedLookupRepository(
               cachedLookupRepository,
             ),
           ),
       _metadata = PipelineMetadata(
         pipelineId: pipelineId,
         supportedDomains: const [RecognitionDomain.packagedProduct],
         version: version,
         capabilities: const [
           'barcode_lookup',
           'product_nutrition',
           'publication_record',
           'source_attribution',
         ],
       );

  final LookupProvider productProvider;
  final LookupProvider publicationProvider;
  final BarcodeDecoderService? barcodeDecoder;
  final PipelineMetadata _metadata;

  @override
  PipelineMetadata get metadata => _metadata;

  /// Returns true when [barcode] is a valid ISBN-10 or ISBN-13.
  static bool isIsbn(String barcode) {
    final normalized = barcode.trim().replaceAll(RegExp(r'[\s-]'), '');
    final validator = ChecksumValidator();
    return validator.validateISBN10(normalized) ||
        validator.validateISBN13(normalized);
  }

  static bool isISBN(String barcode) => isIsbn(barcode);

  bool isIsbnBarcode(String barcode) => isIsbn(barcode);

  Future<LookupResult?> lookup(String barcode) {
    return isIsbn(barcode)
        ? publicationProvider.lookup(barcode)
        : productProvider.lookup(barcode);
  }

  Future<LookupResult?> lookupBarcode(String barcode) => lookup(barcode);

  @override
  Future<UnifiedResult> recognize(PipelineInput input) async {
    final barcode = await _resolveBarcode(input);
    if (barcode == null) {
      return UnifiedResult(
        domain: null,
        label: 'Unresolved product or publication',
        payload: const {'reason': 'no_barcode_found'},
        confidence: 0.0,
        tierUsed: 'barcode_lookup',
        unresolved: true,
        uncertainty: 1.0,
        warnings: const ['No barcode found in input.'],
      );
    }

    final result = await lookup(barcode);
    if (result == null) {
      return UnifiedResult(
        domain: null,
        entity: barcode,
        label: 'Unknown barcode',
        payload: {'barcode': barcode, 'reason': 'not_found'},
        confidence: 0.0,
        tierUsed: 'barcode_lookup',
        unresolved: true,
        uncertainty: 1.0,
        warnings: ['No product or publication record found for $barcode.'],
      );
    }

    final source = SourceAttribution(
      sourceName: result.sourceName ?? 'Unknown source',
      reference: result.sourceUrl,
      sourceType: result.sourceType ?? 'database',
      licence: result.licence,
    );

    final (entity, label, payload) = _buildPayload(result);
    return UnifiedResult(
      domain: RecognitionDomain.packagedProduct,
      entity: entity,
      label: label,
      payload: payload,
      confidence: 0.95,
      dataSource: source,
      tierUsed: result.type == LookupType.publication
          ? 'open_library_isbn'
          : 'open_food_facts_barcode',
      unresolved: false,
      uncertainty: 0.05,
    );
  }

  (String?, String?, Map<String, Object?>) _buildPayload(LookupResult result) {
    final data = result.data;
    if (data is FoodProduct) {
      return (
        data.name ?? result.barcode,
        data.name ?? 'Packaged product',
        {
          'lookup_type': 'product',
          'barcode': result.barcode,
          'name': data.name,
          'brand': data.brand,
          'image_url': data.imageUrl,
          'ingredients': data.ingredients,
          'nutrition': data.nutrition,
        },
      );
    }
    if (data is BookInfo) {
      return (
        data.title ?? result.barcode,
        data.title ?? 'Publication',
        {
          'lookup_type': 'publication',
          'isbn': result.barcode,
          'title': data.title,
          'authors': data.authors,
          'publisher': data.publisher,
          'publish_date': data.publishDate,
          'cover_url': data.coverUrl,
        },
      );
    }
    return (
      result.barcode,
      result.type.name,
      {
        'lookup_type': result.type.name,
        'barcode': result.barcode,
        'data': data,
      },
    );
  }

  Future<String?> _resolveBarcode(PipelineInput input) async {
    final metaBarcode = input.context.metadata['barcode'];
    if (metaBarcode is String && metaBarcode.trim().isNotEmpty) {
      return metaBarcode.trim();
    }

    final metaBarcodes = input.context.metadata['barcodes'];
    if (metaBarcodes is List) {
      for (final item in metaBarcodes) {
        if (item is Map && item['value'] is String) {
          final val = (item['value'] as String).trim();
          if (val.isNotEmpty) {
            return val;
          }
        } else if (item is String && item.trim().isNotEmpty) {
          return item.trim();
        }
      }
    }

    final textContext = input.context.textContext;
    if (textContext != null && textContext.trim().isNotEmpty) {
      return textContext.trim();
    }

    final imagePath = _resolveImagePath(input);
    if (imagePath == null) {
      return null;
    }

    try {
      final decoder = barcodeDecoder ?? BarcodeDecoderService();
      final decoded = await decoder.decode(InputImage.fromFilePath(imagePath));
      if (decoded.isEmpty) {
        return null;
      }
      final valid = decoded.where(
        (b) => b.isValid && b.value.trim().isNotEmpty,
      );
      final selected = valid.isNotEmpty ? valid.first : decoded.first;
      final value = selected.value.trim();
      return value.isEmpty ? null : value;
    } on Exception {
      return null;
    }
  }

  String? _resolveImagePath(PipelineInput input) {
    final candidates = [
      input.imageReference,
      input.context.sceneImageReference,
      if (input.crops.isNotEmpty) input.crops.first.reference,
      if (input.context.crops.isNotEmpty) input.context.crops.first.reference,
    ];
    for (final path in candidates) {
      if (path != null && path.trim().isNotEmpty) {
        return path.trim();
      }
    }
    return null;
  }
}
