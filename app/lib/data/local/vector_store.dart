import 'dart:math' as math;

/// Identifies whether a stored vector originates from recognized text or
/// visual features (HLD §4.2).
enum VectorSourceType {
  resultText('RESULT_TEXT'),
  imageEmbedding('IMAGE_EMBEDDING');

  const VectorSourceType(this.wireValue);

  final String wireValue;

  static VectorSourceType fromWireValue(String value) {
    for (final type in VectorSourceType.values) {
      if (type.wireValue == value) {
        return type;
      }
    }
    throw ArgumentError.value(
      value,
      'value',
      'Unsupported VectorSourceType wire value',
    );
  }
}

/// Normalized embedding entry stored in the on-device vector index (HLD §4.2).
class HistoryVectorEntry {
  const HistoryVectorEntry({
    this.id,
    required this.profileId,
    required this.sourceRecordId,
    required this.sourceType,
    required this.embeddingVector,
    required this.modelVersion,
    required this.updatedAt,
  });

  final int? id;
  final String profileId;
  final int sourceRecordId;
  final VectorSourceType sourceType;
  final List<double> embeddingVector;
  final String modelVersion;
  final DateTime updatedAt;
}

/// Nearest-neighbour match returned by [VectorStore.findSimilar].
class VectorSearchMatch {
  const VectorSearchMatch({
    required this.sourceRecordId,
    required this.sourceType,
    required this.score,
    required this.modelVersion,
  });

  final int sourceRecordId;
  final VectorSourceType sourceType;
  final double score;
  final String modelVersion;
}

/// Returns an L2-normalized copy of [vector], or a zero vector if the norm is 0.
List<double> normalizeL2(List<double> vector) {
  if (vector.isEmpty) {
    return const <double>[];
  }
  var sumSquares = 0.0;
  for (final v in vector) {
    sumSquares += v * v;
  }
  if (sumSquares <= 0.0) {
    return List<double>.filled(vector.length, 0.0, growable: false);
  }
  final norm = math.sqrt(sumSquares);
  return List<double>.generate(
    vector.length,
    (i) => vector[i] / norm,
    growable: false,
  );
}

/// Computes cosine similarity in [-1.0, 1.0] between two equal-length vectors.
double cosineSimilarity(List<double> a, List<double> b) {
  if (a.length != b.length) {
    throw ArgumentError(
      'Vector dimensions must match (${a.length} != ${b.length}).',
    );
  }
  if (a.isEmpty) {
    return 0.0;
  }
  var dot = 0.0;
  var normA = 0.0;
  var normB = 0.0;
  for (var i = 0; i < a.length; i++) {
    final va = a[i];
    final vb = b[i];
    dot += va * vb;
    normA += va * va;
    normB += vb * vb;
  }
  if (normA <= 0.0 || normB <= 0.0) {
    return 0.0;
  }
  return (dot / (math.sqrt(normA) * math.sqrt(normB))).clamp(-1.0, 1.0);
}

/// Common interface for on-device semantic vector storage (HLD §4.2, §5.4).
abstract interface class VectorStore {
  Future<void> upsertVector(HistoryVectorEntry entry);

  Future<void> deleteBySourceRecord({
    required String profileId,
    required int sourceRecordId,
  });

  Future<void> deleteAllForProfile(String profileId);

  Future<List<VectorSearchMatch>> findSimilar({
    required String profileId,
    required List<double> queryVector,
    int topK = 5,
    String? modelVersion,
    VectorSourceType? sourceType,
    double minScore = 0.0,
  });

  Future<int> countForProfile(String profileId, {String? modelVersion});

  Future<List<int>> getStaleSourceRecordIds({
    required String profileId,
    required String activeModelVersion,
  });

  Future<int> deleteStaleVectors({
    required String profileId,
    required String activeModelVersion,
  });

  Future<void> close();
}

/// Deterministic in-memory [VectorStore] for unit testing and fallback use.
class InMemoryVectorStore implements VectorStore {
  final Map<String, HistoryVectorEntry> _entries =
      <String, HistoryVectorEntry>{};
  int _nextId = 1;

  String _compositeKey(
    String profileId,
    int sourceRecordId,
    VectorSourceType sourceType,
  ) => '$profileId::$sourceRecordId::${sourceType.wireValue}';

  @override
  Future<void> upsertVector(HistoryVectorEntry entry) async {
    final key = _compositeKey(
      entry.profileId,
      entry.sourceRecordId,
      entry.sourceType,
    );
    final existing = _entries[key];
    _entries[key] = HistoryVectorEntry(
      id: existing?.id ?? entry.id ?? _nextId++,
      profileId: entry.profileId,
      sourceRecordId: entry.sourceRecordId,
      sourceType: entry.sourceType,
      embeddingVector: normalizeL2(entry.embeddingVector),
      modelVersion: entry.modelVersion,
      updatedAt: entry.updatedAt,
    );
  }

  @override
  Future<void> deleteBySourceRecord({
    required String profileId,
    required int sourceRecordId,
  }) async {
    _entries.removeWhere(
      (_, entry) =>
          entry.profileId == profileId &&
          entry.sourceRecordId == sourceRecordId,
    );
  }

  @override
  Future<void> deleteAllForProfile(String profileId) async {
    _entries.removeWhere((_, entry) => entry.profileId == profileId);
  }

  @override
  Future<List<VectorSearchMatch>> findSimilar({
    required String profileId,
    required List<double> queryVector,
    int topK = 5,
    String? modelVersion,
    VectorSourceType? sourceType,
    double minScore = 0.0,
  }) async {
    if (topK <= 0 || queryVector.isEmpty) {
      return const <VectorSearchMatch>[];
    }
    final normalizedQuery = normalizeL2(queryVector);
    final matches = <VectorSearchMatch>[];

    for (final entry in _entries.values) {
      if (entry.profileId != profileId) {
        continue;
      }
      if (modelVersion != null && entry.modelVersion != modelVersion) {
        continue;
      }
      if (sourceType != null && entry.sourceType != sourceType) {
        continue;
      }
      if (entry.embeddingVector.length != normalizedQuery.length) {
        continue;
      }
      final score = cosineSimilarity(normalizedQuery, entry.embeddingVector);
      if (score >= minScore) {
        matches.add(
          VectorSearchMatch(
            sourceRecordId: entry.sourceRecordId,
            sourceType: entry.sourceType,
            score: score,
            modelVersion: entry.modelVersion,
          ),
        );
      }
    }

    matches.sort((a, b) => b.score.compareTo(a.score));
    if (matches.length <= topK) {
      return List<VectorSearchMatch>.unmodifiable(matches);
    }
    return List<VectorSearchMatch>.unmodifiable(matches.take(topK));
  }

  @override
  Future<int> countForProfile(String profileId, {String? modelVersion}) async {
    var count = 0;
    for (final entry in _entries.values) {
      if (entry.profileId != profileId) {
        continue;
      }
      if (modelVersion != null && entry.modelVersion != modelVersion) {
        continue;
      }
      count++;
    }
    return count;
  }

  @override
  Future<List<int>> getStaleSourceRecordIds({
    required String profileId,
    required String activeModelVersion,
  }) async {
    final ids = <int>{};
    for (final entry in _entries.values) {
      if (entry.profileId == profileId &&
          entry.modelVersion != activeModelVersion) {
        ids.add(entry.sourceRecordId);
      }
    }
    return List<int>.unmodifiable(ids);
  }

  @override
  Future<int> deleteStaleVectors({
    required String profileId,
    required String activeModelVersion,
  }) async {
    final before = _entries.length;
    _entries.removeWhere(
      (_, entry) =>
          entry.profileId == profileId &&
          entry.modelVersion != activeModelVersion,
    );
    return before - _entries.length;
  }

  @override
  Future<void> close() async {
    _entries.clear();
  }
}
