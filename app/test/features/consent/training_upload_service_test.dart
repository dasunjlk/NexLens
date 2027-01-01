import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/consent/data/consent_repository.dart';
import 'package:nexlens/features/consent/data/training_upload_service.dart';
import 'package:nexlens/features/consent/models/consent_record.dart';

class _InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }
}

class _FakeStorageClient implements TrainingStorageClient {
  String? lastBucket;
  String? lastPath;
  Uint8List? lastBytes;
  String? lastContentType;
  TrainingContribution? lastContribution;

  @override
  Future<void> uploadObject({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    lastBucket = bucket;
    lastPath = path;
    lastBytes = bytes;
    lastContentType = contentType;
  }

  @override
  Future<TrainingContribution> insertContributionRow(
    TrainingContribution contribution,
  ) async {
    lastContribution = contribution;
    return contribution;
  }
}

void main() {
  late _InMemorySecureStorage storage;
  late ConsentRepository repo;
  late _FakeStorageClient client;
  late TrainingUploadService service;

  setUp(() {
    storage = _InMemorySecureStorage();
    repo = ConsentRepository(storage: storage);
    client = _FakeStorageClient();
    service = TrainingUploadService(
      consentRepository: repo,
      storageClient: client,
    );
  });

  group('ConsentRecord', () {
    test('round-trips JSON for active consent', () {
      final now = DateTime.now().toUtc();
      final record = ConsentRecord(
        id: 'consent-1',
        userId: 'user-1',
        scope: ConsentScope.trainingContribution,
        policyVersion: 'v1.0',
        granted: true,
        grantedAt: now,
      );

      final parsed = ConsentRecord.fromJson(record.toJson());
      expect(parsed.id, 'consent-1');
      expect(parsed.scope, ConsentScope.trainingContribution);
      expect(parsed.isActive, isTrue);
      expect(parsed.revokedAt, isNull);
    });

    test('copyWithRevoked clears active state and sets revokedAt', () {
      final record = ConsentRecord(
        id: 'consent-1',
        userId: 'user-1',
        scope: ConsentScope.trainingContribution,
        policyVersion: 'v1.0',
        granted: true,
        grantedAt: DateTime.now().toUtc(),
      );

      final revoked = record.copyWithRevoked(DateTime.now().toUtc());
      expect(revoked.granted, isFalse);
      expect(revoked.revokedAt, isNotNull);
      expect(revoked.isActive, isFalse);
    });
  });

  group('TrainingUploadService', () {
    test('blocks upload when no consent exists', () async {
      expect(
        () => service.uploadOptedInImage(
          contributionId: 'contrib-1',
          userId: 'user-1',
          domain: TrainingDomain.floraFauna,
          fileName: 'leaf.jpg',
          metadataFreeBytes: Uint8List.fromList([1, 2, 3]),
          contentType: 'image/jpeg',
        ),
        throwsA(isA<ConsentRequiredException>()),
      );
      expect(client.lastBucket, isNull);
    });

    test('blocks upload after consent is revoked', () async {
      final active = await repo.grantConsent(
        id: 'consent-1',
        userId: 'user-1',
        scope: ConsentScope.trainingContribution,
        policyVersion: 'v1.0',
      );
      await repo.revokeConsent(active);

      expect(
        () => service.uploadOptedInImage(
          contributionId: 'contrib-2',
          userId: 'user-1',
          domain: TrainingDomain.preparedFood,
          fileName: 'dish.jpg',
          metadataFreeBytes: Uint8List.fromList([4, 5, 6]),
          contentType: 'image/jpeg',
        ),
        throwsA(isA<ConsentRequiredException>()),
      );
      expect(client.lastBucket, isNull);
    });

    test(
      'uploads with user-prefixed path when active consent exists',
      () async {
        final active = await repo.grantConsent(
          id: 'consent-1',
          userId: 'user-1',
          scope: ConsentScope.trainingContribution,
          policyVersion: 'v1.0',
        );

        final result = await service.uploadOptedInImage(
          contributionId: 'contrib-3',
          userId: 'user-1',
          domain: TrainingDomain.floraFauna,
          fileName: 'hibiscus flower.jpg',
          metadataFreeBytes: Uint8List.fromList([7, 8, 9]),
          contentType: 'image/jpeg',
        );

        expect(client.lastBucket, 'training-images');
        expect(client.lastPath, 'user-1/flora_fauna/hibiscus_flower.jpg');
        expect(result.consentId, active.id);
        expect(result.storagePath, 'user-1/flora_fauna/hibiscus_flower.jpg');
      },
    );

    test('rejects empty image payload even with active consent', () async {
      await repo.grantConsent(
        id: 'consent-1',
        userId: 'user-1',
        scope: ConsentScope.trainingContribution,
        policyVersion: 'v1.0',
      );

      expect(
        () => service.uploadOptedInImage(
          contributionId: 'contrib-4',
          userId: 'user-1',
          domain: TrainingDomain.text,
          fileName: 'empty.jpg',
          metadataFreeBytes: Uint8List(0),
          contentType: 'image/jpeg',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
