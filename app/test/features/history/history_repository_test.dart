import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/data/local/app_database.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/auth/data/auth_repository.dart';
import 'package:nexlens/features/history/data/history_repository.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart' as policy;

void main() {
  test('resolveLocalUserId extracts JWT sub, falls back to email or local', () {
    final jwtPayload = base64Url.encode(
      utf8.encode(jsonEncode({'sub': 'supabase-uid-42'})),
    );
    final sessionWithSub = AuthSession(
      accessToken: 'hdr.$jwtPayload.sig',
      refreshToken: 'ref',
      email: 'user@example.com',
    );
    expect(resolveLocalUserId(sessionWithSub), equals('supabase-uid-42'));

    const sessionEmailOnly = AuthSession(
      accessToken: 'opaque-token',
      refreshToken: 'ref',
      email: 'fallback@example.com',
    );
    expect(
      resolveLocalUserId(sessionEmailOnly),
      equals('fallback@example.com'),
    );

    expect(resolveLocalUserId(null), equals('local'));
  });

  test('HistoryRepository saves, round-trips UnifiedResult, logs routing, and deletes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = HistoryRepository(database: db);

    final result = UnifiedResult(
      domain: RecognitionDomain.equation,
      entity: '2x + 3 = 11',
      label: 'Linear equation',
      payload: {
        'parsed_expression': '2*x + 3 = 11',
        'solution': 'x = 4',
        'steps': ['Subtract 3', 'Divide by 2'],
      },
      confidence: 0.94,
      dataSource: SourceAttribution(
        sourceName: 'SymPy',
        sourceType: 'symbolic_solver',
      ),
      tierUsed: 'cloud',
      warnings: ['Verify OCR'],
    );

    final captureId = await repository.saveRecognition(
      userId: 'user-1',
      imagePath: '/tmp/eq.jpg',
      result: result,
    );

    await repository.saveRoutingDecisionLog(
      userId: 'user-1',
      captureId: captureId,
      log: policy.RoutingDecisionLog(
        strategy: RouterStrategy.deterministicPrefilter,
        topConfidence: 0.94,
        threshold: 0.5,
        action: policy.RoutingAction.autoDispatch,
        selectedDomains: [RecognitionDomain.equation],
        overridden: false,
        latencyMs: 42,
      ),
    );

    final items = await repository.getHistoryForUser('user-1');
    expect(items, hasLength(1));
    final item = items.single;
    expect(item.captureId, equals(captureId));
    expect(item.displayTitle, equals('Linear equation'));
    expect(item.result.domain, equals(RecognitionDomain.equation));
    expect(item.result.payload['solution'], equals('x = 4'));
    expect(item.result.dataSource?.sourceName, equals('SymPy'));
    expect(item.result.warnings, equals(['Verify OCR']));

    final logs = await db.getRoutingDecisionLogsForUser('user-1');
    expect(logs, hasLength(1));
    expect(logs.single.action, equals('auto_dispatch'));

    await repository.deleteHistoryItem(captureId, 'user-1');
    expect(await repository.getHistoryForUser('user-1'), isEmpty);
    expect(await db.getRoutingDecisionLogsForUser('user-1'), isEmpty);
  });

  test(
    'HistoryRepository isolates corrupt payload_json rows and returns valid rows',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = HistoryRepository(database: db);

      final validCaptureId = await repository.saveRecognition(
        userId: 'user-1',
        imagePath: '/tmp/valid.jpg',
        result: UnifiedResult(
          domain: RecognitionDomain.text,
          entity: 'Note',
          label: 'Valid Note',
          payload: {'transcription': 'Hello world'},
          confidence: 0.92,
          dataSource: SourceAttribution(
            sourceName: 'ML Kit OCR',
            sourceType: 'on_device',
          ),
        ),
      );

      final corruptCaptureId = await db.insertCapture(
        CapturesCompanion.insert(userId: 'user-1', imagePath: '/tmp/bad.jpg'),
      );
      await db.insertResult(
        RecognitionResultsCompanion.insert(
          captureId: corruptCaptureId,
          domain: 'text',
          confidence: 0.5,
          payloadJson: '{not-valid-json',
        ),
      );

      final items = await repository.getHistoryForUser('user-1');
      expect(items, hasLength(1));
      expect(items.single.captureId, equals(validCaptureId));
      expect(items.single.displayTitle, equals('Valid Note'));
    },
  );
}
