import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/data/local/app_database.dart';

void main() {
  test(
    'AppDatabase inserts and retrieves CRUD records across all 7 tables',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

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

  test('getHistoryForUser isolates users, orders newest first, and deletes cascade', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final c1 = await db.insertCapture(
      CapturesCompanion.insert(
        userId: 'user-a',
        imagePath: '/tmp/a1.jpg',
        createdAt: Value(DateTime.utc(2026, 12, 1, 10, 0)),
      ),
    );
    await db.insertResult(
      RecognitionResultsCompanion.insert(
        captureId: c1,
        domain: 'text',
        confidence: 0.9,
        payloadJson: '{}',
      ),
    );

    final c2 = await db.insertCapture(
      CapturesCompanion.insert(
        userId: 'user-a',
        imagePath: '/tmp/a2.jpg',
        createdAt: Value(DateTime.utc(2026, 12, 2, 10, 0)),
      ),
    );
    await db.insertResult(
      RecognitionResultsCompanion.insert(
        captureId: c2,
        domain: 'equation',
        confidence: 0.88,
        payloadJson: '{}',
      ),
    );
    await db
        .into(db.conversationMessages)
        .insert(
          ConversationMessagesCompanion.insert(
            captureId: c2,
            role: 'user',
            message: 'Explain step 1',
          ),
        );
    await db.insertRoutingDecisionLog(
      RoutingDecisionLogsCompanion.insert(
        captureId: Value(c2),
        userId: 'user-a',
        strategy: const Value('deterministic_prefilter'),
        topConfidence: const Value(0.88),
        threshold: 0.5,
        action: 'auto_dispatch',
        selectedDomainsJson: '["equation"]',
      ),
    );

    final otherCapture = await db.insertCapture(
      CapturesCompanion.insert(userId: 'user-b', imagePath: '/tmp/b1.jpg'),
    );
    await db.insertResult(
      RecognitionResultsCompanion.insert(
        captureId: otherCapture,
        domain: 'packaged_product',
        confidence: 0.95,
        payloadJson: '{}',
      ),
    );

    final userAHistory = await db.getHistoryForUser('user-a');
    expect(userAHistory.map((row) => row.capture.id), equals([c2, c1]));

    final userALogs = await db.getRoutingDecisionLogsForUser('user-a');
    expect(userALogs.length, equals(1));
    expect(userALogs.first.captureId, equals(c2));

    // Deleting as wrong user does nothing
    await db.deleteCaptureAndRelated(c2, 'user-b');
    expect((await db.getHistoryForUser('user-a')).length, equals(2));

    // Deleting as owner removes capture, result, message, and routing log
    await db.deleteCaptureAndRelated(c2, 'user-a');
    final remaining = await db.getHistoryForUser('user-a');
    expect(remaining.map((row) => row.capture.id), equals([c1]));
    expect(await db.select(db.conversationMessages).get(), isEmpty);
    expect(await db.getRoutingDecisionLogsForUser('user-a'), isEmpty);
  });

  test(
    'getHistoryForUser isolates users, orders newest first, and deletes cascade',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final c1 = await db.insertCapture(
        CapturesCompanion.insert(
          userId: 'user-a',
          imagePath: '/tmp/a1.jpg',
          createdAt: Value(DateTime.utc(2026, 12, 1, 10, 0)),
        ),
      );
      await db.insertResult(
        RecognitionResultsCompanion.insert(
          captureId: c1,
          domain: 'text',
          confidence: 0.9,
          payloadJson: '{}',
        ),
      );

      final c2 = await db.insertCapture(
        CapturesCompanion.insert(
          userId: 'user-a',
          imagePath: '/tmp/a2.jpg',
          createdAt: Value(DateTime.utc(2026, 12, 2, 10, 0)),
        ),
      );
      await db.insertResult(
        RecognitionResultsCompanion.insert(
          captureId: c2,
          domain: 'equation',
          confidence: 0.88,
          payloadJson: '{}',
        ),
      );
      await db
          .into(db.conversationMessages)
          .insert(
            ConversationMessagesCompanion.insert(
              captureId: c2,
              role: 'user',
              message: 'Explain step 1',
            ),
          );
      await db.insertRoutingDecisionLog(
        RoutingDecisionLogsCompanion.insert(
          captureId: Value(c2),
          userId: 'user-a',
          strategy: const Value('deterministic_prefilter'),
          topConfidence: const Value(0.88),
          threshold: 0.5,
          action: 'auto_dispatch',
          selectedDomainsJson: '["equation"]',
        ),
      );

      final otherCapture = await db.insertCapture(
        CapturesCompanion.insert(
          userId: 'user-b',
          imagePath: '/tmp/b1.jpg',
        ),
      );
      await db.insertResult(
        RecognitionResultsCompanion.insert(
          captureId: otherCapture,
          domain: 'packaged_product',
          confidence: 0.95,
          payloadJson: '{}',
        ),
      );

      final userAHistory = await db.getHistoryForUser('user-a');
      expect(userAHistory.map((row) => row.capture.id), equals([c2, c1]));

      final userALogs = await db.getRoutingDecisionLogsForUser('user-a');
      expect(userALogs.length, equals(1));
      expect(userALogs.first.captureId, equals(c2));

      // Deleting as wrong user does nothing
      await db.deleteCaptureAndRelated(c2, 'user-b');
      expect((await db.getHistoryForUser('user-a')).length, equals(2));

      // Deleting as owner removes capture, result, message, and routing log
      await db.deleteCaptureAndRelated(c2, 'user-a');
      final remaining = await db.getHistoryForUser('user-a');
      expect(remaining.map((row) => row.capture.id), equals([c1]));
      expect(await db.select(db.conversationMessages).get(), isEmpty);
      expect(await db.getRoutingDecisionLogsForUser('user-a'), isEmpty);
    },
  );
}
