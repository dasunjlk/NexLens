import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/data/local/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'AppDatabase inserts and retrieves CRUD records across all 7 tables',
    () async {
      // 1. UserProfiles
      await db
          .into(db.userProfiles)
          .insert(
            UserProfilesCompanion.insert(
              id: 'user-123',
              email: 'test@nexlens.com',
              displayName: const Value('Test User'),
            ),
          );

      // 2. Captures
      final captureId = await db.insertCapture(
        const CapturesCompanion(
          userId: Value('user-123'),
          imagePath: Value('/local/path/img.jpg'),
          width: Value(1920),
          height: Value(1080),
        ),
      );
      expect(captureId, equals(1));

      // 3. RecognitionResults
      await db.insertResult(
        RecognitionResultsCompanion(
          captureId: Value(captureId),
          domain: const Value('text'),
          confidence: const Value(0.95),
          payloadJson: const Value('{"transcription": "Hello World"}'),
        ),
      );

      // 4. ConversationMessages
      await db
          .into(db.conversationMessages)
          .insert(
            ConversationMessagesCompanion.insert(
              captureId: captureId,
              role: 'user',
              message: 'What does this say?',
            ),
          );

      // 5. ApiCaches
      await db
          .into(db.apiCaches)
          .insert(
            ApiCachesCompanion.insert(
              cacheKey: '1234567890',
              provider: 'open_food_facts',
              responseJson: '{"name": "Organic Cereal"}',
              expiresAt: DateTime.now().add(const Duration(days: 7)),
            ),
          );

      // 6. CostLogs
      await db
          .into(db.costLogs)
          .insert(
            CostLogsCompanion.insert(
              endpoint: '/recognize',
              modelTier: 'edge',
              cost: 0.0,
              latencyMs: 150,
            ),
          );

      // 7. ConsentRecords
      await db
          .into(db.consentRecords)
          .insert(
            ConsentRecordsCompanion.insert(
              userId: 'user-123',
              granted: true,
              scope: 'training_data_contribution',
            ),
          );

      // Query Assertions
      final captures = await db.getAllCaptures();
      expect(captures.length, equals(1));
      expect(captures.first.imagePath, equals('/local/path/img.jpg'));

      final result = await db.getResultForCapture(captureId);
      expect(result, isNotNull);
      expect(result!.domain, equals('text'));
      expect(result.confidence, equals(0.95));

      final profiles = await db.select(db.userProfiles).get();
      expect(profiles.length, equals(1));

      final messages = await db.select(db.conversationMessages).get();
      expect(messages.length, equals(1));

      final cache = await db.select(db.apiCaches).get();
      expect(cache.length, equals(1));

      final costs = await db.select(db.costLogs).get();
      expect(costs.length, equals(1));

      final consents = await db.select(db.consentRecords).get();
      expect(consents.length, equals(1));
    },
  );

  test(
    'AppDatabase.create() creates database with secure key storage',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();

      final tempDir = await Directory.systemTemp.createTemp('db_test');
      try {
        final dbInstance = await AppDatabase.create(
          storage: storage,
          dbName: 'test_encrypted.sqlite',
          dbFolder: tempDir,
        );

        final key = await storage.read(key: 'db_encryption_key');
        expect(key, isNotNull);
        expect(key!.length, greaterThan(20)); // 256-bit base64 key string

        await dbInstance.close();
      } finally {
        await tempDir.delete(recursive: true);
      }
    },
  );
}
