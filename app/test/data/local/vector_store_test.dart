import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/data/local/vector_store.dart';

void main() {
  group('VectorSourceType', () {
    test('round-trips wire values and rejects unknown values', () {
      expect(
        VectorSourceType.fromWireValue('RESULT_TEXT'),
        equals(VectorSourceType.resultText),
      );
      expect(
        VectorSourceType.fromWireValue('IMAGE_EMBEDDING'),
        equals(VectorSourceType.imageEmbedding),
      );
      expect(
        () => VectorSourceType.fromWireValue('UNKNOWN'),
        throwsArgumentError,
      );
    });
  });

  group('Vector math helpers', () {
    test('normalizeL2 handles empty, zero, and non-zero vectors', () {
      expect(normalizeL2(const []), isEmpty);
      expect(normalizeL2(const [0.0, 0.0, 0.0]), equals([0.0, 0.0, 0.0]));

      final unit = normalizeL2(const [3.0, 4.0]);
      expect(unit[0], closeTo(0.6, 1e-6));
      expect(unit[1], closeTo(0.8, 1e-6));
    });

    test('cosineSimilarity handles identical, orthogonal, opposite, and edge cases', () {
      expect(cosineSimilarity(const [], const []), equals(0.0));
      expect(cosineSimilarity(const [0.0, 0.0], const [1.0, 0.0]), equals(0.0));
      expect(
        cosineSimilarity(const [1.0, 0.0], const [1.0, 0.0]),
        closeTo(1.0, 1e-6),
      );
      expect(
        cosineSimilarity(const [1.0, 0.0], const [0.0, 1.0]),
        closeTo(0.0, 1e-6),
      );
      expect(
        cosineSimilarity(const [1.0, 0.0], const [-1.0, 0.0]),
        closeTo(-1.0, 1e-6),
      );
      expect(
        () => cosineSimilarity(const [1.0], const [1.0, 2.0]),
        throwsArgumentError,
      );
    });
  });

  group('InMemoryVectorStore', () {
    late InMemoryVectorStore store;

    setUp(() {
      store = InMemoryVectorStore();
    });

    tearDown(() async {
      await store.close();
    });

    test('isolates profiles, ranks by cosine similarity, and respects topK/minScore', () async {
      final now = DateTime.utc(2026, 12, 29);

      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-a',
          sourceRecordId: 1,
          sourceType: VectorSourceType.resultText,
          embeddingVector: const [1.0, 0.0, 0.0],
          modelVersion: 'v1',
          updatedAt: now,
        ),
      );
      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-a',
          sourceRecordId: 2,
          sourceType: VectorSourceType.resultText,
          embeddingVector: const [0.8, 0.6, 0.0],
          modelVersion: 'v1',
          updatedAt: now,
        ),
      );
      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-a',
          sourceRecordId: 3,
          sourceType: VectorSourceType.imageEmbedding,
          embeddingVector: const [0.0, 1.0, 0.0],
          modelVersion: 'v1',
          updatedAt: now,
        ),
      );
      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-b',
          sourceRecordId: 99,
          sourceType: VectorSourceType.resultText,
          embeddingVector: const [1.0, 0.0, 0.0],
          modelVersion: 'v1',
          updatedAt: now,
        ),
      );

      final matches = await store.findSimilar(
        profileId: 'user-a',
        queryVector: const [1.0, 0.0, 0.0],
        topK: 2,
        sourceType: VectorSourceType.resultText,
        minScore: 0.5,
      );

      expect(matches, hasLength(2));
      expect(matches[0].sourceRecordId, equals(1));
      expect(matches[0].score, closeTo(1.0, 1e-6));
      expect(matches[1].sourceRecordId, equals(2));
      expect(matches[1].score, closeTo(0.8, 1e-6));
      expect(matches.any((m) => m.sourceRecordId == 99), isFalse);
    });

    test('supports upsert, deleteBySourceRecord, deleteAllForProfile, and stale version cleanup', () async {
      final now = DateTime.utc(2026, 12, 29);

      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-a',
          sourceRecordId: 10,
          sourceType: VectorSourceType.resultText,
          embeddingVector: const [1.0, 0.0],
          modelVersion: 'v1',
          updatedAt: now,
        ),
      );
      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-a',
          sourceRecordId: 11,
          sourceType: VectorSourceType.resultText,
          embeddingVector: const [0.0, 1.0],
          modelVersion: 'v2',
          updatedAt: now,
        ),
      );

      expect(await store.countForProfile('user-a'), equals(2));
      expect(
        await store.countForProfile('user-a', modelVersion: 'v2'),
        equals(1),
      );

      final staleIds = await store.getStaleSourceRecordIds(
        profileId: 'user-a',
        activeModelVersion: 'v2',
      );
      expect(staleIds, equals([10]));

      final removedStale = await store.deleteStaleVectors(
        profileId: 'user-a',
        activeModelVersion: 'v2',
      );
      expect(removedStale, equals(1));
      expect(await store.countForProfile('user-a'), equals(1));

      await store.deleteBySourceRecord(profileId: 'user-a', sourceRecordId: 11);
      expect(await store.countForProfile('user-a'), equals(0));

      await store.upsertVector(
        HistoryVectorEntry(
          profileId: 'user-b',
          sourceRecordId: 12,
          sourceType: VectorSourceType.resultText,
          embeddingVector: const [1.0, 0.0],
          modelVersion: 'v2',
          updatedAt: now,
        ),
      );
      await store.deleteAllForProfile('user-b');
      expect(await store.countForProfile('user-b'), equals(0));
    });
  });
}
