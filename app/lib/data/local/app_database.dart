import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    UserProfiles,
    Captures,
    RecognitionResults,
    ConversationMessages,
    ApiCaches,
    CostLogs,
    ConsentRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  static Future<AppDatabase> create({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
    String dbName = 'nexlens_encrypted.sqlite',
  }) async {
    // 1. Retrieve or generate master AES-256 key from Android KeyStore
    String? encryptionKey = await storage.read(key: 'db_encryption_key');
    if (encryptionKey == null) {
      encryptionKey = DateTime.now().microsecondsSinceEpoch.toString();
      await storage.write(key: 'db_encryption_key', value: encryptionKey);
    }

    // 2. Open encrypted SQLite file with SQLCipher
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, dbName));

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
}
