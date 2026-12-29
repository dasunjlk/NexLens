import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/data/local/app_database.dart';
import 'package:nexlens/data/local/vector_store.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/history/data/history_repository.dart';
import 'package:nexlens/features/history/data/history_semantic_index.dart';
import 'package:nexlens/features/history/domain/history_item.dart';
import 'package:nexlens/ml/text_embedding_service.dart';

class _ThrowingVectorStore implements VectorStore {
  @override
  Future<void> upsertVector(HistoryVectorEntry entry) async {
    throw StateError('Simulated vector store failure');
  }

  @override
  Future<void> deleteBySourceRecord({
    required String profileId,
    required int sourceRecordId,
  }) async {
    throw StateError('Simulated vector delete failure');
  }

  @override
  Future<void> deleteAllForProfile(String profileId) async {}

  @override
  Future<List<VectorSearchMatch>> findSimilar({
    required String profileId,
    required List<double> queryVector,
    int topK = 5,
    String? modelVersion,
    VectorSourceType? sourceType,
    double minScore = 0.0,
  }) async => const [];

  @override
  Future<int> countForProfile(String profileId, {String? modelVersion}) async =>
      0;

  @override
  Future<List<int>> getStaleSourceRecordIds({
    required String profileId,
    required String activeModelVersion,
  }) async => const [];

  @override
  Future<int> deleteStaleVectors({
    required String profileId,
    required String activeModelVersion,
  }) async => 0;

  @override
  Future<void> close() async {}
}

void main() {
  group('HistorySemanticIndex', () {
    late InMemoryVectorStore vectorStore;
    late HashingFallbackTextEmbeddingService embeddingService;
    late HistorySemanticIndex semanticIndex;

    setUp(() {
      vectorStore = InMemoryVectorStore();
      embeddingService = const HashingFallbackTextEmbeddingService();
      semanticIndex = HistorySemanticIndex(
        vectorStore: vectorStore,
        embeddingService: embeddingService,
      );
    });

    tearDown(() async {
      await vectorStore.close();
    });

    test(
      'indexes results, searches by meaning per profile, and removes on delete',
      () async {
        final productResult = UnifiedResult(
          domain: RecognitionDomain.packagedProduct,
          label: 'Dark Chocolate Bar',
          payload: {'brand': 'Lindt', 'ingredients_text': 'cocoa butter sugar'},
          confidence: 0.95,
          dataSource: SourceAttribution(
            sourceName: 'Open Food Facts',
            sourceType: 'api',
          ),
        );
        final equationResult = UnifiedResult(
          domain: RecognitionDomain.equation,
          label: 'Quadratic Equation',
          payload: {
            'parsed_expression': 'x^2 - 5x + 6 = 0',
            'solution': 'x = 2, 3',
          },
          confidence: 0.91,
          dataSource: SourceAttribution(
            sourceName: 'SymPy',
            sourceType: 'symbolic_solver',
          ),
        );

        expect(
          await semanticIndex.indexResult(
            userId: 'user-1',
            captureId: 1,
            result: productResult,
          ),
          isTrue,
        );
        expect(
          await semanticIndex.indexResult(
            userId: 'user-1',
            captureId: 2,
            result: equationResult,
          ),
          isTrue,
        );
        expect(
          await semanticIndex.indexResult(
            userId: 'user-2',
            captureId: 3,
            result: productResult,
          ),
          isTrue,
        );

        final matches = await semanticIndex.search(
          userId: 'user-1',
          query: 'chocolate cocoa',
          topK: 2,
        );
        expect(matches, isNotEmpty);
        expect(matches.first.sourceRecordId, equals(1));
        expect(matches.any((m) => m.sourceRecordId == 3), isFalse);

        expect(
          await semanticIndex.search(userId: 'user-1', query: '   '),
          isEmpty,
        );

        await semanticIndex.removeCapture(userId: 'user-1', captureId: 1);
        expect(await vectorStore.countForProfile('user-1'), equals(1));

        await semanticIndex.removeAllForUser('user-1');
        expect(await vectorStore.countForProfile('user-1'), equals(0));
        expect(await vectorStore.countForProfile('user-2'), equals(1));
      },
    );

    test(
      'rebuilds stale vectors when embedding model_version changes (DR-05)',
      () async {
        await vectorStore.upsertVector(
          HistoryVectorEntry(
            profileId: 'user-1',
            sourceRecordId: 10,
            sourceType: VectorSourceType.resultText,
            embeddingVector: List<double>.filled(384, 0.1),
            modelVersion: 'old-model-v0',
            updatedAt: DateTime.utc(2026, 12, 1),
          ),
        );

        final items = [
          HistoryItem(
            captureId: 10,
            userId: 'user-1',
            imagePath: '/tmp/food.jpg',
            createdAt: DateTime.utc(2026, 12, 1),
            result: UnifiedResult(
              domain: RecognitionDomain.preparedFood,
              label: 'Margherita Pizza',
              payload: {'dish_name': 'Margherita Pizza'},
              confidence: 0.89,
              dataSource: SourceAttribution(
                sourceName: 'Gemini Flash',
                sourceType: 'cloud',
              ),
            ),
          ),
        ];

        final rebuilt = await semanticIndex.rebuildStaleEntries(
          userId: 'user-1',
          items: items,
        );
        expect(rebuilt, equals(1));
        expect(
          await vectorStore.getStaleSourceRecordIds(
            profileId: 'user-1',
            activeModelVersion: embeddingService.modelVersion,
          ),
          isEmpty,
        );

        final matches = await semanticIndex.search(
          userId: 'user-1',
          query: 'pizza',
          topK: 1,
        );
        expect(matches, hasLength(1));
        expect(matches.single.sourceRecordId, equals(10));
        expect(
          matches.single.modelVersion,
          equals(embeddingService.modelVersion),
        );
      },
    );
  });

  group('HistoryRepository + HistorySemanticIndex integration', () {
    test(
      'saveRecognition indexes vector and deleteHistoryItem purges it',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final vectorStore = InMemoryVectorStore();
        addTearDown(vectorStore.close);
        final semanticIndex = HistorySemanticIndex(
          vectorStore: vectorStore,
          embeddingService: const HashingFallbackTextEmbeddingService(),
        );
        final repository = HistoryRepository(
          database: db,
          semanticIndex: semanticIndex,
        );

        final captureId = await repository.saveRecognition(
          userId: 'user-1',
          imagePath: '/tmp/plant.jpg',
          result: UnifiedResult(
            domain: RecognitionDomain.floraFauna,
            label: 'Monstera deliciosa',
            payload: {'common_name': 'Swiss cheese plant'},
            confidence: 0.88,
            dataSource: SourceAttribution(
              sourceName: 'Pl@ntNet',
              sourceType: 'api',
            ),
          ),
        );

        expect(await vectorStore.countForProfile('user-1'), equals(1));

        await repository.deleteHistoryItem(captureId, 'user-1');
        expect(await vectorStore.countForProfile('user-1'), equals(0));
      },
    );

    test('vector indexing failure does not break saveRecognition or deleteHistoryItem', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = HistoryRepository(
        database: db,
        semanticIndex: HistorySemanticIndex(
          vectorStore: _ThrowingVectorStore(),
          embeddingService: const HashingFallbackTextEmbeddingService(),
        ),
      );

      final captureId = await repository.saveRecognition(
        userId: 'user-1',
        imagePath: '/tmp/text.jpg',
        result: UnifiedResult(
          domain: RecognitionDomain.text,
          label: 'Receipt',
          payload: {'transcription': 'Total 12.50'},
          confidence: 0.95,
          dataSource: SourceAttribution(
            sourceName: 'ML Kit OCR',
            sourceType: 'on_device',
          ),
        ),
      );

      expect(await repository.getHistoryForUser('user-1'), hasLength(1));
      await repository.deleteHistoryItem(captureId, 'user-1');
      expect(await repository.getHistoryForUser('user-1'), isEmpty);
    });
  });
}
