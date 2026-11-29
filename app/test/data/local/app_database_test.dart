import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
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
    'AppDatabase inserts and retrieves capture with recognition result',
    () async {
      final captureId = await db.insertCapture(
        const CapturesCompanion(
          userId: Value('user-123'),
          imagePath: Value('/local/path/img.jpg'),
          width: Value(1920),
          height: Value(1080),
        ),
      );

      expect(captureId, equals(1));

      await db.insertResult(
        RecognitionResultsCompanion(
          captureId: Value(captureId),
          domain: const Value('text'),
          confidence: const Value(0.95),
          payloadJson: const Value('{"transcription": "Hello World"}'),
        ),
      );

      final captures = await db.getAllCaptures();
      expect(captures.length, equals(1));
      expect(captures.first.imagePath, equals('/local/path/img.jpg'));

      final result = await db.getResultForCapture(captureId);
      expect(result, isNotNull);
      expect(result!.domain, equals('text'));
      expect(result.confidence, equals(0.95));
    },
  );
}
