import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/consent_record.dart';

abstract class ConsentRemoteDataSource {
  Future<ConsentRecord> insertConsent(ConsentRecord record);
  Future<ConsentRecord> updateConsent(ConsentRecord record);
}

class ConsentRepository {
  ConsentRepository({
    FlutterSecureStorage? storage,
    this._remote,
  })  : _storage = storage ?? const FlutterSecureStorage();

  static const _trainingConsentKey = 'nexlens_training_consent_v1';
  static const _privacyNoticeKey = 'nexlens_privacy_notice_v1';

  final FlutterSecureStorage _storage;
  final ConsentRemoteDataSource? _remote;

  String _keyForScope(ConsentScope scope) => switch (scope) {
        ConsentScope.trainingContribution => _trainingConsentKey,
        ConsentScope.privacyNotice => _privacyNoticeKey,
      };

  Future<ConsentRecord?> getCachedConsent(ConsentScope scope) async {
    final raw = await _storage.read(key: _keyForScope(scope));
    if (raw == null || raw.isEmpty) return null;
    try {
      return ConsentRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<ConsentRecord?> getActiveTrainingConsent() async {
    final record = await getCachedConsent(ConsentScope.trainingContribution);
    if (record == null || !record.isActive) return null;
    return record;
  }

  Future<ConsentRecord> grantConsent({
    required String id,
    required String userId,
    required ConsentScope scope,
    required String policyVersion,
  }) async {
    final record = ConsentRecord(
      id: id,
      userId: userId,
      scope: scope,
      policyVersion: policyVersion,
      granted: true,
      grantedAt: DateTime.now().toUtc(),
    );

    final persisted =
        _remote != null ? await _remote.insertConsent(record) : record;
    await _storage.write(
      key: _keyForScope(scope),
      value: jsonEncode(persisted.toJson()),
    );
    return persisted;
  }

  Future<ConsentRecord> revokeConsent(ConsentRecord activeRecord) async {
    final revoked = activeRecord.copyWithRevoked(DateTime.now().toUtc());
    final persisted =
        _remote != null ? await _remote.updateConsent(revoked) : revoked;
    await _storage.write(
      key: _keyForScope(activeRecord.scope),
      value: jsonEncode(persisted.toJson()),
    );
    return persisted;
  }
}
