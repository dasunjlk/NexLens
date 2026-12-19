import '../../../domain/pipeline/contracts.dart';

/// A persisted recognition entry combining capture metadata and its structured result.
class HistoryItem {
  const HistoryItem({
    required this.captureId,
    required this.userId,
    required this.imagePath,
    required this.createdAt,
    required this.result,
  });

  final int captureId;
  final String userId;
  final String imagePath;
  final DateTime createdAt;
  final UnifiedResult result;

  RecognitionDomain? get domain => result.domain;

  double get confidence => result.confidence;

  String get displayTitle {
    final label = result.label?.trim();
    if (label != null && label.isNotEmpty) {
      return label;
    }
    final entity = result.entity?.trim();
    if (entity != null && entity.isNotEmpty) {
      return entity;
    }
    return switch (result.domain) {
      RecognitionDomain.text => 'Text Recognition',
      RecognitionDomain.packagedProduct => 'Packaged Product',
      RecognitionDomain.preparedFood => 'Prepared Food',
      RecognitionDomain.floraFauna => 'Flora & Fauna',
      RecognitionDomain.equation => 'Equation',
      null => 'Unresolved Capture',
    };
  }
}
