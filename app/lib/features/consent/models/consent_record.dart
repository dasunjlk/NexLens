enum ConsentScope {
  trainingContribution('training_contribution'),
  privacyNotice('privacy_notice');

  const ConsentScope(this.wireValue);
  final String wireValue;

  static ConsentScope fromWireValue(String value) {
    return ConsentScope.values.firstWhere(
      (s) => s.wireValue == value,
      orElse: () => throw FormatException('Unknown consent_scope: $value'),
    );
  }
}

enum TrainingDomain {
  text('text'),
  packagedProduct('packaged_product'),
  preparedFood('prepared_food'),
  floraFauna('flora_fauna'),
  equation('equation');

  const TrainingDomain(this.wireValue);
  final String wireValue;

  static TrainingDomain fromWireValue(String value) {
    return TrainingDomain.values.firstWhere(
      (d) => d.wireValue == value,
      orElse: () => throw FormatException('Unknown training domain: $value'),
    );
  }
}

class ConsentRecord {
  ConsentRecord({
    required this.id,
    required this.userId,
    required this.scope,
    required this.policyVersion,
    required this.granted,
    required this.grantedAt,
    this.revokedAt,
  }) : assert(
          (granted && revokedAt == null) || (!granted && revokedAt != null),
          'Violates chk_consent_revocation_state: granted=true requires '
          'revokedAt==null; granted=false requires revokedAt!=null.',
        );

  final String id;
  final String userId;
  final ConsentScope scope;
  final String policyVersion;
  final bool granted;
  final DateTime grantedAt;
  final DateTime? revokedAt;

  bool get isActive => granted && revokedAt == null;

  ConsentRecord copyWithRevoked(DateTime timestamp) => ConsentRecord(
        id: id,
        userId: userId,
        scope: scope,
        policyVersion: policyVersion,
        granted: false,
        grantedAt: grantedAt,
        revokedAt: timestamp.toUtc(),
      );

  factory ConsentRecord.fromJson(Map<String, dynamic> json) {
    return ConsentRecord(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      scope: ConsentScope.fromWireValue(json['consent_scope'] as String),
      policyVersion: json['policy_version'] as String,
      granted: json['granted'] as bool,
      grantedAt: DateTime.parse(json['granted_at'] as String).toUtc(),
      revokedAt: json['revoked_at'] != null
          ? DateTime.parse(json['revoked_at'] as String).toUtc()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'consent_scope': scope.wireValue,
        'policy_version': policyVersion,
        'granted': granted,
        'granted_at': grantedAt.toUtc().toIso8601String(),
        'revoked_at': revokedAt?.toUtc().toIso8601String(),
      };
}

class TrainingContribution {
  const TrainingContribution({
    required this.id,
    required this.userId,
    required this.consentId,
    required this.domain,
    required this.storagePath,
  });

  final String id;
  final String userId;
  final String consentId;
  final TrainingDomain domain;
  final String storagePath;

  factory TrainingContribution.fromJson(Map<String, dynamic> json) {
    return TrainingContribution(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      consentId: json['consent_id'] as String,
      domain: TrainingDomain.fromWireValue(json['domain'] as String),
      storagePath: json['storage_path'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'consent_id': consentId,
        'domain': domain.wireValue,
        'storage_path': storagePath,
      };
}
