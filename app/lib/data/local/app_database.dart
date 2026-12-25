import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';

import 'tables.dart';

part 'app_database.g.dart';

String _generateSecure256BitKey() {
  final random = Random.secure();
  final values = List<int>.generate(32, (i) => random.nextInt(256));
  return base64Url.encode(values);
}

class DatabaseEncryptionKeyMissingException implements Exception {
  const DatabaseEncryptionKeyMissingException({required this.dbPath});

  final String dbPath;

  @override
  String toString() =>
      'DatabaseEncryptionKeyMissingException: Missing db_encryption_key for existing database at $dbPath.';
}

@DriftDatabase(
  tables: [
    UserProfiles,
    Captures,
    RecognitionResults,
    ConversationMessages,
    ApiCaches,
    CostLogs,
    ConsentRecords,
    RoutingDecisionLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(routingDecisionLogs);
      }
    },
  );

  static Future<AppDatabase> create({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
    String dbName = 'nexlens_encrypted.sqlite',
    Directory? dbFolder,
  }) async {
    // 1. Resolve database file path before key generation so key-loss is detected
    final folder = dbFolder ?? await getApplicationDocumentsDirectory();
    final file = File(p.join(folder.path, dbName));

    // 2. Retrieve or generate cryptographically secure 256-bit key from Android KeyStore
    String? encryptionKey = await storage.read(key: 'db_encryption_key');
    if (encryptionKey == null || encryptionKey.isEmpty) {
      if (await file.exists()) {
        throw DatabaseEncryptionKeyMissingException(dbPath: file.path);
      }
      encryptionKey = _generateSecure256BitKey();
      await storage.write(key: 'db_encryption_key', value: encryptionKey);
    }

    // 3. Open encrypted SQLite database with SQLCipher (256-bit AES)
    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
    }

    final executor = NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute("PRAGMA key = '$encryptionKey';");
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );

    return AppDatabase(executor);
  }

  // CRUD Query Helpers
  Future<int> insertCapture(CapturesCompanion capture) =>
      into(captures).insert(capture);

  Future<int> insertResult(RecognitionResultsCompanion result) =>
      into(recognitionResults).insert(result);

  Future<List<Capture>> getAllCaptures() => select(captures).get();

  Future<RecognitionResult?> getResultForCapture(int captureId) => (select(
    recognitionResults,
  )..where((r) => r.captureId.equals(captureId))).getSingleOrNull();

  static String scopedApiCacheKey(String provider, String cacheKey) =>
      '$provider:$cacheKey';

  Future<ApiCache?> getApiCache(String cacheKey, {String? provider}) {
    final effectiveKey = provider == null
        ? cacheKey
        : scopedApiCacheKey(provider, cacheKey);
    return (select(
      apiCaches,
    )..where((cache) => cache.cacheKey.equals(effectiveKey))).getSingleOrNull();
  }

  Future<int> saveApiCache(ApiCachesCompanion cache) {
    final provider = cache.provider.present ? cache.provider.value : null;
    final rawKey = cache.cacheKey.present ? cache.cacheKey.value : null;
    final effectiveCache =
        (provider != null && rawKey != null && !rawKey.startsWith('$provider:'))
        ? cache.copyWith(cacheKey: Value(scopedApiCacheKey(provider, rawKey)))
        : cache;
    return into(apiCaches).insertOnConflictUpdate(effectiveCache);
  }

  Future<int> deleteExpiredCaches() =>
      (delete(apiCaches)..where(
            (cache) => cache.expiresAt.isSmallerOrEqualValue(DateTime.now()),
          ))
          .go();

  Future<int> insertRoutingDecisionLog(RoutingDecisionLogsCompanion entry) =>
      into(routingDecisionLogs).insert(entry);

  Future<List<RoutingDecisionLog>> getRoutingDecisionLogsForUser(
    String userId,
  ) =>
      (select(routingDecisionLogs)
            ..where((log) => log.userId.equals(userId))
            ..orderBy([
              (log) => OrderingTerm.desc(log.createdAt),
              (log) => OrderingTerm.desc(log.id),
            ]))
          .get();

  Future<List<({Capture capture, RecognitionResult result})>> getHistoryForUser(
    String userId, {
    int? limit,
    int offset = 0,
  }) async {
    if (limit != null && limit <= 0) {
      return const [];
    }

    final query =
        select(captures).join([
            innerJoin(
              recognitionResults,
              recognitionResults.captureId.equalsExp(captures.id),
            ),
          ])
          ..where(captures.userId.equals(userId))
          ..orderBy([
            OrderingTerm.desc(captures.createdAt),
            OrderingTerm.desc(captures.id),
          ]);

    if (limit != null) {
      query.limit(limit, offset: offset < 0 ? 0 : offset);
    }

    final rows = await query.get();
    return rows
        .map(
          (row) => (
            capture: row.readTable(captures),
            result: row.readTable(recognitionResults),
          ),
        )
        .toList(growable: false);
  }

  Future<String?> deleteCaptureAndRelated(int captureId, String userId) async {
    final imagePath = await transaction<String?>(() async {
      final owned =
          await (select(
                captures,
              )..where((c) => c.id.equals(captureId) & c.userId.equals(userId)))
              .getSingleOrNull();
      if (owned == null) {
        return null;
      }

      await (delete(
        conversationMessages,
      )..where((m) => m.captureId.equals(captureId))).go();
      await (delete(
        recognitionResults,
      )..where((r) => r.captureId.equals(captureId))).go();
      await (delete(
        routingDecisionLogs,
      )..where((l) => l.captureId.equals(captureId))).go();
      await (delete(captures)..where((c) => c.id.equals(captureId))).go();
      return owned.imagePath;
    });

    if (imagePath != null && imagePath.trim().isNotEmpty) {
      await _deleteFileSafely(imagePath);
    }
    return imagePath;
  }

  /// Deletes all local captures, results, conversations, routing logs,
  /// consent records, profile rows, and image files belonging to [userId]
  /// (SRS FR-07; HLD §7.4).
  Future<void> deleteAllDataForUser(String userId) async {
    final imagePaths = await transaction<List<String>>(() async {
      final userCaptures = await (select(
        captures,
      )..where((c) => c.userId.equals(userId))).get();
      final captureIds = userCaptures.map((c) => c.id).toList(growable: false);

      if (captureIds.isNotEmpty) {
        await (delete(
          conversationMessages,
        )..where((m) => m.captureId.isIn(captureIds))).go();
        await (delete(
          recognitionResults,
        )..where((r) => r.captureId.isIn(captureIds))).go();
      }

      await (delete(
        routingDecisionLogs,
      )..where((l) => l.userId.equals(userId))).go();
      await (delete(captures)..where((c) => c.userId.equals(userId))).go();
      await (delete(
        consentRecords,
      )..where((c) => c.userId.equals(userId))).go();
      await (delete(userProfiles)..where((p) => p.id.equals(userId))).go();

      return userCaptures
          .map((c) => c.imagePath)
          .where((path) => path.trim().isNotEmpty)
          .toList(growable: false);
    });

    for (final path in imagePaths) {
      await _deleteFileSafely(path);
    }
  }

  Future<void> _deleteFileSafely(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Ignore filesystem errors after DB rows are already deleted.
    }
  }
}
