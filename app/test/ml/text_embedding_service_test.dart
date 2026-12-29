import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/data/local/vector_store.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/ml/text_embedding_service.dart';

void main() {
  group('buildIndexableTextFromResult', () {
    test('extracts domain, label, entity, and payload fields', () {
      final result = UnifiedResult(
        domain: RecognitionDomain.packagedProduct,
        entity: 'Oreo',
        label: 'Chocolate Sandwich Cookies',
        payload: {
          'product_name': 'Oreo Original',
          'brand': 'Nabisco',
          'ingredients': ['sugar', 'flour', 'cocoa'],
        },
        confidence: 0.92,
        dataSource: SourceAttribution(
          sourceName: 'Open Food Facts',
          sourceType: 'api',
        ),
      );

      final text = buildIndexableTextFromResult(result);
      expect(text, contains('packaged_product'));
      expect(text, contains('Chocolate Sandwich Cookies'));
      expect(text, contains('Oreo Original'));
      expect(text, contains('Nabisco'));
      expect(text, contains('cocoa'));
    });

    test('handles unresolved capture and truncates very long text', () {
      final unresolved = UnifiedResult(
        domain: null,
        payload: {},
        confidence: 0.2,
        unresolved: true,
      );
      expect(
        buildIndexableTextFromResult(unresolved),
        equals('unresolved capture'),
      );

      final longText = UnifiedResult(
        domain: RecognitionDomain.text,
        payload: {'transcription': 'word ' * 600},
        confidence: 0.9,
        dataSource: SourceAttribution(
          sourceName: 'ML Kit OCR',
          sourceType: 'on_device',
        ),
      );
      expect(
        buildIndexableTextFromResult(longText).length,
        lessThanOrEqualTo(2000),
      );
    });
  });

  group('HashingFallbackTextEmbeddingService', () {
    const service = HashingFallbackTextEmbeddingService();

    test(
      'returns normalized 384-dim vectors and zero vector for empty input',
      () async {
        final empty = await service.embedText('   ');
        expect(empty, hasLength(384));
        expect(empty.every((v) => v == 0.0), isTrue);

        final vec = await service.embedText('chocolate cookies snack');
        expect(vec, hasLength(384));
        expect(cosineSimilarity(vec, vec), closeTo(1.0, 1e-6));
      },
    );

    test('scores related queries higher than unrelated queries', () async {
      final cookieVec = await service.embedText('chocolate cookies snack');
      final relatedVec = await service.embedText('chocolate snack');
      final equationVec = await service.embedText(
        'quadratic equation calculus',
      );

      final simRelated = cosineSimilarity(cookieVec, relatedVec);
      final simUnrelated = cosineSimilarity(cookieVec, equationVec);

      expect(simRelated, greaterThan(simUnrelated));
      expect(simRelated, greaterThan(0.3));
    });
  });

  group('EmbeddingConfig', () {
    test('provides expected defaults', () {
      const config = EmbeddingConfig();
      expect(config.dimensions, equals(384));
      expect(config.maxSequenceLength, equals(128));
      expect(config.modelVersion, equals('minilm-l6-v2-int8-v1'));
    });
  });
}
