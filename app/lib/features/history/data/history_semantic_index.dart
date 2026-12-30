import '../../../data/local/vector_store.dart';
import '../../../domain/pipeline/contracts.dart';
import '../../../ml/text_embedding_service.dart';
import '../domain/history_item.dart';

/// Coordinates on-device text embedding generation and vector index lifecycle
/// for local recognition history (HLD §3.12, §4.2; SRS FR-98, FR-100, DR-05).
class HistorySemanticIndex {
  const HistorySemanticIndex({
    required this.vectorStore,
    required this.embeddingService,
    DateTime Function()? now,
  }) : _now = now ?? _defaultNow;

  final VectorStore vectorStore;
  final TextEmbeddingService embeddingService;
  final DateTime Function() _now;

  static DateTime _defaultNow() => DateTime.now().toUtc();

  /// Generates and upserts a `RESULT_TEXT` embedding for [captureId].
  Future<bool> indexResult({
    required String userId,
    required int captureId,
    required UnifiedResult result,
  }) async {
    final text = buildIndexableTextFromResult(result);
    if (text.isEmpty) {
      return false;
    }

    final embedding = await embeddingService.embedText(text);
    if (embedding.isEmpty) {
      return false;
    }

    await vectorStore.upsertVector(
      HistoryVectorEntry(
        profileId: userId,
        sourceRecordId: captureId,
        sourceType: VectorSourceType.resultText,
        embeddingVector: embedding,
        modelVersion: embeddingService.modelVersion,
        updatedAt: _now(),
      ),
    );
    return true;
  }

  /// Purges all vector entries associated with [captureId] for [userId]
  /// (SRS FR-100; HLD §4.2).
  Future<void> removeCapture({required String userId, required int captureId}) {
    return vectorStore.deleteBySourceRecord(
      profileId: userId,
      sourceRecordId: captureId,
    );
  }

  /// Purges all vector entries belonging to [userId] (SRS FR-07; HLD §7.4).
  Future<void> removeAllForUser(String userId) {
    return vectorStore.deleteAllForProfile(userId);
  }

  /// Rebuilds vectors whose `model_version` does not match the active
  /// [TextEmbeddingService.modelVersion] and removes orphaned stale entries
  /// (SRS DR-05; HLD §4.2).
  Future<int> rebuildStaleEntries({
    required String userId,
    required List<HistoryItem> items,
  }) async {
    final activeVersion = embeddingService.modelVersion;
    final staleIds = await vectorStore.getStaleSourceRecordIds(
      profileId: userId,
      activeModelVersion: activeVersion,
    );
    if (staleIds.isEmpty) {
      return 0;
    }

    final staleSet = staleIds.toSet();
    var rebuiltCount = 0;
    for (final item in items) {
      if (item.userId != userId || !staleSet.contains(item.captureId)) {
        continue;
      }
      final indexed = await indexResult(
        userId: userId,
        captureId: item.captureId,
        result: item.result,
      );
      if (indexed) {
        rebuiltCount++;
      }
    }

    await vectorStore.deleteStaleVectors(
      profileId: userId,
      activeModelVersion: activeVersion,
    );
    return rebuiltCount;
  }

  /// Queries the top-[topK] nearest history items for [query], strictly
  /// filtered by [userId] and the active embedding [modelVersion].
  Future<List<VectorSearchMatch>> search({
    required String userId,
    required String query,
    int topK = 5,
    double minScore = 0.0,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || topK <= 0) {
      return const <VectorSearchMatch>[];
    }

    final queryVector = await embeddingService.embedText(trimmed);
    return vectorStore.findSimilar(
      profileId: userId,
      queryVector: queryVector,
      topK: topK,
      modelVersion: embeddingService.modelVersion,
      sourceType: VectorSourceType.resultText,
      minScore: minScore,
    );
  }
}
