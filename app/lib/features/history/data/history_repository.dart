import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../data/local/app_database.dart' as db;
import '../../../domain/pipeline/contracts.dart';
import '../../auth/data/auth_repository.dart';
import '../../router/uncertainty_policy.dart' as policy;
import '../domain/history_item.dart';
import 'history_semantic_index.dart';

/// Resolves the local user identifier used to isolate on-device history records.
String resolveLocalUserId(AuthSession? session) {
  if (session == null) {
    return 'local';
  }
  final tokenParts = session.accessToken.split('.');
  if (tokenParts.length == 3) {
    try {
      final normalized = base64Url.normalize(tokenParts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(decoded);
      if (payload is Map<String, dynamic>) {
        final sub = payload['sub'];
        if (sub is String && sub.trim().isNotEmpty) {
          return sub.trim();
        }
      }
    } catch (_) {
      // Fall back to email when token payload cannot be decoded.
    }
  }
  final email = session.email?.trim();
  if (email != null && email.isNotEmpty) {
    return email;
  }
  return 'local';
}

/// Repository for reading, persisting, and deleting on-device recognition history.
class HistoryRepository {
  const HistoryRepository({
    required this.database,
    this.semanticIndex,
    this.semanticIndexLoader,
  });

  final db.AppDatabase database;
  final HistorySemanticIndex? semanticIndex;
  final Future<HistorySemanticIndex?> Function()? semanticIndexLoader;

  Future<HistorySemanticIndex?> _resolveSemanticIndex() async {
    if (semanticIndex != null) {
      return semanticIndex;
    }
    if (semanticIndexLoader != null) {
      return semanticIndexLoader!();
    }
    return null;
  }

  Future<int> saveRecognition({
    required String userId,
    required String imagePath,
    required UnifiedResult result,
    int width = 0,
    int height = 0,
    double? qualityScore,
  }) async {
    final captureId = await database.transaction(() async {
      final insertedCaptureId = await database.insertCapture(
        db.CapturesCompanion.insert(
          userId: userId,
          imagePath: imagePath,
          width: Value(width),
          height: Value(height),
          qualityScore: Value(qualityScore),
        ),
      );

      await database.insertResult(
        db.RecognitionResultsCompanion.insert(
          captureId: insertedCaptureId,
          domain: result.domain?.wireValue ?? 'unresolved',
          confidence: result.confidence,
          entity: Value(result.entity),
          label: Value(result.label),
          payloadJson: jsonEncode(result.toJson()),
          dataSource: Value(result.dataSource?.sourceName),
          unresolved: Value(result.unresolved),
        ),
      );

      return insertedCaptureId;
    });

    try {
      final index = await _resolveSemanticIndex();
      if (index != null) {
        await index.indexResult(
          userId: userId,
          captureId: captureId,
          result: result,
        );
      }
    } catch (e) {
      debugPrint('Semantic vector indexing skipped for capture $captureId: $e');
    }

    return captureId;
  }

  Future<int> saveRoutingDecisionLog({
    required String userId,
    required policy.RoutingDecisionLog log,
    int? captureId,
  }) {
    return database.insertRoutingDecisionLog(
      db.RoutingDecisionLogsCompanion.insert(
        captureId: Value(captureId),
        userId: userId,
        strategy: Value(log.strategy?.wireValue),
        topConfidence: Value(log.topConfidence),
        threshold: log.threshold,
        action: log.action.wireValue,
        selectedDomainsJson: jsonEncode(
          log.selectedDomains.map((d) => d.wireValue).toList(growable: false),
        ),
        overridden: Value(log.overridden),
        latencyMs: Value(log.latencyMs),
        costUsd: Value(log.costUsd),
      ),
    );
  }

  Future<List<HistoryItem>> getHistoryForUser(
    String userId, {
    int? limit,
    int offset = 0,
  }) async {
    final rows = await database.getHistoryForUser(
      userId,
      limit: limit,
      offset: offset,
    );
    final items = <HistoryItem>[];
    for (final row in rows) {
      try {
        items.add(
          HistoryItem(
            captureId: row.capture.id,
            userId: row.capture.userId,
            imagePath: row.capture.imagePath,
            createdAt: row.capture.createdAt,
            result: _decodeUnifiedResult(row.result),
          ),
        );
      } catch (e) {
        debugPrint(
          'Skipping corrupt history row ${row.capture.id}: ${e.runtimeType}',
        );
      }
    }
    return List<HistoryItem>.unmodifiable(items);
  }

  Future<void> deleteHistoryItem(int captureId, String userId) async {
    await database.deleteCaptureAndRelated(captureId, userId);
    try {
      final index = await _resolveSemanticIndex();
      if (index != null) {
        await index.removeCapture(userId: userId, captureId: captureId);
      }
    } catch (e) {
      debugPrint('Semantic vector deletion skipped for capture $captureId: $e');
    }
  }

  UnifiedResult _decodeUnifiedResult(db.RecognitionResult row) {
    final decoded = jsonDecode(row.payloadJson);
    if (decoded is Map<String, dynamic>) {
      final rawMap = Map<String, Object?>.from(decoded);
      if (rawMap.containsKey('confidence') &&
          (rawMap.containsKey('domain') || rawMap['unresolved'] == true)) {
        return UnifiedResult.fromJson(rawMap);
      }

      final domain = row.unresolved
          ? null
          : RecognitionDomain.fromJson(row.domain);
      return UnifiedResult(
        domain: domain,
        entity: row.entity,
        label: row.label,
        payload: rawMap,
        confidence: row.confidence,
        dataSource: row.unresolved
            ? null
            : SourceAttribution(
                sourceName: row.dataSource ?? 'local_history',
                sourceType: 'local_cache',
              ),
        unresolved: row.unresolved,
      );
    }
    throw const FormatException('Invalid stored recognition payload JSON.');
  }
}
