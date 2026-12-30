import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../objectbox.g.dart';
import 'vector_store.dart';

/// Default embedding vector dimensionality (MiniLM-class sentence encoder).
const int defaultEmbeddingDimensions = 384;

/// ObjectBox entity representing a semantic vector entry for local history
/// search (HLD §4.2, §5.4).
@Entity()
class HistoryVectorRecord {
  HistoryVectorRecord({
    this.id = 0,
    required this.profileId,
    required this.sourceRecordId,
    required this.sourceType,
    required this.embeddingVector,
    required this.modelVersion,
    required this.updatedAt,
  });

  @Id()
  int id;

  @Index()
  String profileId;

  @Index()
  int sourceRecordId;

  String sourceType;

  @HnswIndex(
    dimensions: defaultEmbeddingDimensions,
    distanceType: VectorDistanceType.cosine,
  )
  @Property(type: PropertyType.floatVector)
  List<double> embeddingVector;

  String modelVersion;

  @Property(type: PropertyType.date)
  DateTime updatedAt;
}

/// ObjectBox-backed [VectorStore] implementation using HNSW cosine similarity
/// and strict per-profile isolation (HLD §4.2, §7.3; SRS DR-05, FR-100).
class ObjectBoxVectorStore implements VectorStore {
  ObjectBoxVectorStore._(this._store)
    : _box = _store.box<HistoryVectorRecord>();

  final Store _store;
  final Box<HistoryVectorRecord> _box;

  /// Opens or creates the ObjectBox vector store inside app-private storage.
  static Future<ObjectBoxVectorStore> create({Directory? directory}) async {
    final baseDir = directory ?? await getApplicationSupportDirectory();
    final storeDir = Directory(p.join(baseDir.path, 'nexlens_vectors'));
    if (!await storeDir.exists()) {
      await storeDir.create(recursive: true);
    }
    final store = await openStore(directory: storeDir.path);
    return ObjectBoxVectorStore._(store);
  }

  @override
  Future<void> upsertVector(HistoryVectorEntry entry) async {
    final normalized = normalizeL2(entry.embeddingVector);
    final query = _box
        .query(
          HistoryVectorRecord_.profileId.equals(entry.profileId) &
              HistoryVectorRecord_.sourceRecordId.equals(entry.sourceRecordId) &
              HistoryVectorRecord_.sourceType.equals(
                entry.sourceType.wireValue,
              ),
        )
        .build();
    try {
      final existing = query.findFirst();
      final record = HistoryVectorRecord(
        id: existing?.id ?? 0,
        profileId: entry.profileId,
        sourceRecordId: entry.sourceRecordId,
        sourceType: entry.sourceType.wireValue,
        embeddingVector: normalized,
        modelVersion: entry.modelVersion,
        updatedAt: entry.updatedAt,
      );
      _box.put(record);
    } finally {
      query.close();
    }
  }

  @override
  Future<void> deleteBySourceRecord({
    required String profileId,
    required int sourceRecordId,
  }) async {
    final query = _box
        .query(
          HistoryVectorRecord_.profileId.equals(profileId) &
              HistoryVectorRecord_.sourceRecordId.equals(sourceRecordId),
        )
        .build();
    try {
      query.remove();
    } finally {
      query.close();
    }
  }

  @override
  Future<void> deleteAllForProfile(String profileId) async {
    final query = _box
        .query(HistoryVectorRecord_.profileId.equals(profileId))
        .build();
    try {
      query.remove();
    } finally {
      query.close();
    }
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

    Condition<HistoryVectorRecord> condition =
        HistoryVectorRecord_.profileId.equals(profileId) &
        HistoryVectorRecord_.embeddingVector.nearestNeighborsF32(
          normalizedQuery,
          topK,
        );
    if (modelVersion != null) {
      condition =
          condition & HistoryVectorRecord_.modelVersion.equals(modelVersion);
    }
    if (sourceType != null) {
      condition =
          condition &
          HistoryVectorRecord_.sourceType.equals(sourceType.wireValue);
    }

    final query = _box.query(condition).build();
    try {
      final resultsWithScores = query.findWithScores();
      final matches = <VectorSearchMatch>[];
      for (final item in resultsWithScores) {
        // ObjectBox cosine distance is (1 - cosine_similarity) in [0, 2].
        final similarity = (1.0 - item.score).clamp(-1.0, 1.0);
        if (similarity < minScore) {
          continue;
        }
        matches.add(
          VectorSearchMatch(
            sourceRecordId: item.object.sourceRecordId,
            sourceType: VectorSourceType.fromWireValue(item.object.sourceType),
            score: similarity,
            modelVersion: item.object.modelVersion,
          ),
        );
      }
      matches.sort((a, b) => b.score.compareTo(a.score));
      return List<VectorSearchMatch>.unmodifiable(matches);
    } finally {
      query.close();
    }
  }

  @override
  Future<int> countForProfile(String profileId, {String? modelVersion}) async {
    Condition<HistoryVectorRecord> condition = HistoryVectorRecord_.profileId
        .equals(profileId);
    if (modelVersion != null) {
      condition =
          condition & HistoryVectorRecord_.modelVersion.equals(modelVersion);
    }
    final query = _box.query(condition).build();
    try {
      return query.count();
    } finally {
      query.close();
    }
  }

  @override
  Future<List<int>> getStaleSourceRecordIds({
    required String profileId,
    required String activeModelVersion,
  }) async {
    final query = _box
        .query(
          HistoryVectorRecord_.profileId.equals(profileId) &
              HistoryVectorRecord_.modelVersion.notEquals(activeModelVersion),
        )
        .build();
    try {
      final stale = query.find();
      final ids = stale.map((record) => record.sourceRecordId).toSet();
      return List<int>.unmodifiable(ids);
    } finally {
      query.close();
    }
  }

  @override
  Future<int> deleteStaleVectors({
    required String profileId,
    required String activeModelVersion,
  }) async {
    final query = _box
        .query(
          HistoryVectorRecord_.profileId.equals(profileId) &
              HistoryVectorRecord_.modelVersion.notEquals(activeModelVersion),
        )
        .build();
    try {
      return query.remove();
    } finally {
      query.close();
    }
  }

  @override
  Future<void> close() async {
    _store.close();
  }
}
