import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

import '../../../../domain/pipeline/contracts.dart';
import '../../../../domain/pipeline/pipeline.dart';
import '../../barcode/services/barcode_decoder_service.dart';
import '../../barcode/validators/checksum_validator.dart';
import '../../enrichment/services/offer_enrichment_service.dart';
import '../../enrichment/sources/mock_offer_source.dart';
import '../interfaces/lookup_provider.dart';
import '../models/book_info.dart';
import '../models/food_product.dart';
import '../models/lookup_failure.dart';
import '../models/lookup_outcome.dart';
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
    OfferEnrichmentService? offerEnrichmentService,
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
       _offerEnrichmentService =
           offerEnrichmentService ??
           OfferEnrichmentService(provider: MockOfferSource()),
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
  final OfferEnrichmentService _offerEnrichmentService;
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

  Future<LookupOutcome> lookup(String barcode) {
    return isIsbn(barcode)
        ? publicationProvider.lookup(barcode)
        : productProvider.lookup(barcode);
  }

  Future<LookupOutcome> lookupBarcode(String barcode) => lookup(barcode);

  @override
  Future<UnifiedResult> recognize(PipelineInput input) async {
    final resolution = await _resolveBarcode(input);
    final barcode = resolution.barcode;
    if (barcode == null) {
      final invalidChecksum = resolution.invalidDetected;
      return UnifiedResult(
        domain: null,
        label: invalidChecksum
            ? 'Invalid barcode'
            : 'Unresolved product or publication',
        payload: {
          'reason': invalidChecksum ? 'invalid_checksum' : 'no_barcode_found',
        },
        confidence: 0.0,
        tierUsed: 'barcode_lookup',
        unresolved: true,
        uncertainty: 1.0,
        warnings: [
          if (invalidChecksum)
            'The barcode could not be validated. Please retake the photo with the full barcode clearly in focus.'
          else
            'No barcode found in input.',
        ],
      );
    }

    final outcome = await lookup(barcode);
    final result = outcome.data;
    if (result == null) {
      final failure =
          outcome.failure ??
          const LookupFailure(
            LookupFailureType.unknown,
            message: 'No product or publication record was returned.',
          );
      final reason = _failureCode(failure);
      final message = _failureMessage(failure);
      return UnifiedResult(
        domain: null,
        entity: barcode,
        label: message,
        payload: {
          'barcode': barcode,
          'reason': reason,
          'fetched_at': outcome.fetchedAt?.toIso8601String(),
          'is_cached': outcome.isCached,
          'is_stale': outcome.isStale,
        },
        confidence: 0.0,
        tierUsed: 'barcode_lookup',
        unresolved: true,
        uncertainty: 1.0,
        warnings: [message],
      );
    }

    final source = SourceAttribution(
      sourceName: result.sourceName ?? 'Unknown source',
      reference: result.sourceUrl,
      sourceType: result.sourceType ?? 'database',
      licence: result.licence,
    );

    final (entity, label, resultPayload) = _buildPayload(result);
    final offers = result.type == LookupType.product
        ? await _offerEnrichmentService.fetchOffers(result.barcode)
        : null;
    final payload = {
      ...resultPayload,
      if (offers != null)
        'offers': offers.success
            ? offers.offers.map((offer) => offer.toJson()).toList()
            : const [],
      'fetched_at': outcome.fetchedAt?.toIso8601String(),
      'is_cached': outcome.isCached,
      'is_stale': outcome.isStale,
      'reason': outcome.failure == null ? null : _failureCode(outcome.failure!),
    };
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
      warnings: [
        if (outcome.isStale)
          'Showing cached information. This data may be outdated.',
        if (outcome.failure != null) _failureMessage(outcome.failure!),
      ],
    );
  }

  String _failureCode(LookupFailure failure) => switch (failure.type) {
    LookupFailureType.offline => 'offline',
    LookupFailureType.timeout => 'timeout',
    LookupFailureType.rateLimited => 'rate_limited',
    LookupFailureType.serverError => 'server_error',
    LookupFailureType.cacheMiss => 'not_found',
    LookupFailureType.unknown => 'unknown',
  };

  String _failureMessage(LookupFailure failure) => switch (failure.type) {
    LookupFailureType.offline =>
      'No internet connection. Please check your connection.',
    LookupFailureType.timeout => 'The request timed out. Please try again.',
    LookupFailureType.rateLimited =>
      'Too many requests. Please try again later.',
    LookupFailureType.serverError =>
      'The product service is temporarily unavailable.',
    LookupFailureType.cacheMiss => 'Product not found.',
    LookupFailureType.unknown => 'Something went wrong. Please try again.',
  };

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

  Future<({String? barcode, bool invalidDetected})> _resolveBarcode(
    PipelineInput input,
  ) async {
    final validator = ChecksumValidator();
    var invalidDetected = false;
    final metaBarcode = input.context.metadata['barcode'];
    if (metaBarcode is String && metaBarcode.trim().isNotEmpty) {
      final value = metaBarcode.trim();
      if (validator.validate(value)) {
        return (barcode: value, invalidDetected: false);
      }
      invalidDetected = true;
    }

    final metaBarcodes = input.context.metadata['barcodes'];
    if (metaBarcodes is List) {
      for (final item in metaBarcodes) {
        if (item is Map) {
          final candidate = item['value'];
          if (candidate is String && candidate.trim().isNotEmpty) {
            final value = candidate.trim();
            if (item['is_valid'] == true && validator.validate(value)) {
              return (barcode: value, invalidDetected: invalidDetected);
            }
            invalidDetected = true;
          }
        } else if (item is String && item.trim().isNotEmpty) {
          final value = item.trim();
          if (validator.validate(value)) {
            return (barcode: value, invalidDetected: invalidDetected);
          }
          invalidDetected = true;
        }
      }
    }

    final imagePath = _resolveImagePath(input);
    if (imagePath == null) {
      return (barcode: null, invalidDetected: invalidDetected);
    }

    try {
      final decoder = barcodeDecoder ?? BarcodeDecoderService();
      final decoded = await decoder.decode(InputImage.fromFilePath(imagePath));
      for (final barcode in decoded) {
        final value = barcode.value.trim();
        if (value.isEmpty) {
          continue;
        }
        if (barcode.isValid && validator.validate(value)) {
          return (barcode: value, invalidDetected: invalidDetected);
        }
        invalidDetected = true;
      }
      return (barcode: null, invalidDetected: invalidDetected);
    } on Exception {
      return (barcode: null, invalidDetected: invalidDetected);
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
