import 'dart:typed_data';

import '../models/consent_record.dart';
import 'consent_repository.dart';

class ConsentRequiredException implements Exception {
  const ConsentRequiredException(this.message);
  final String message;

  @override
  String toString() => 'ConsentRequiredException: $message';
}

abstract class TrainingStorageClient {
  Future<void> uploadObject({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  });

  Future<TrainingContribution> insertContributionRow(
    TrainingContribution contribution,
  );
}

class TrainingUploadService {
  const TrainingUploadService({
    required this._consentRepository,
    required this._storageClient,
  });

  static const bucketName = 'training-images';

  final ConsentRepository _consentRepository;
  final TrainingStorageClient _storageClient;

  static String buildStoragePath({
    required String userId,
    required TrainingDomain domain,
    required String fileName,
  }) {
    final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return '$userId/${domain.wireValue}/$cleanName';
  }

  Future<TrainingContribution> uploadOptedInImage({
    required String contributionId,
    required String userId,
    required TrainingDomain domain,
    required String fileName,
    required Uint8List metadataFreeBytes,
    required String contentType,
  }) async {
    final consent = await _consentRepository.getActiveTrainingConsent();
    if (consent == null ||
        consent.scope != ConsentScope.trainingContribution ||
        !consent.isActive) {
      throw const ConsentRequiredException(
        'Active training_contribution consent is required before upload.',
      );
    }

    if (metadataFreeBytes.isEmpty) {
      throw ArgumentError('Image payload cannot be empty.');
    }

    final path = buildStoragePath(
      userId: userId,
      domain: domain,
      fileName: fileName,
    );

    await _storageClient.uploadObject(
      bucket: bucketName,
      path: path,
      bytes: metadataFreeBytes,
      contentType: contentType,
    );

    final row = TrainingContribution(
      id: contributionId,
      userId: userId,
      consentId: consent.id,
      domain: domain,
      storagePath: path,
    );

    return _storageClient.insertContributionRow(row);
  }
}
