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
    // 1. Retrieve or generate cryptographically secure 256-bit key from Android KeyStore
    String? encryptionKey = await storage.read(key: 'db_encryption_key');
    if (encryptionKey == null) {
      encryptionKey = _generateSecure256BitKey();
      await storage.write(key: 'db_encryption_key', value: encryptionKey);
    }

    // 2. Open encrypted SQLite database with SQLCipher (256-bit AES)
    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
    }
    final folder = dbFolder ?? await getApplicationDocumentsDirectory();
    final file = File(p.join(folder.path, dbName));

    final executor = NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute("PRAGMA key = '$encryptionKey';");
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

  Future<ApiCache?> getApiCache(String cacheKey) => (select(
    apiCaches,
  )..where((cache) => cache.cacheKey.equals(cacheKey))).getSingleOrNull();

  Future<int> saveApiCache(ApiCachesCompanion cache) =>
      into(apiCaches).insertOnConflictUpdate(cache);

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
    String userId,
  ) async {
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

  Future<void> deleteCaptureAndRelated(int captureId, String userId) {
    return transaction(() async {
      final owned =
          await (select(
                captures,
              )..where((c) => c.id.equals(captureId) & c.userId.equals(userId)))
              .getSingleOrNull();
      if (owned == null) {
        return;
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
    });
  }
}
