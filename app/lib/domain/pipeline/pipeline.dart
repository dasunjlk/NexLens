import 'contracts.dart';

enum PipelineHealth {
  healthy,
  degraded,
  unavailable,
}

class PipelineMetadata {
  PipelineMetadata({
    required this.pipelineId,
    required List<RecognitionDomain> supportedDomains,
    required this.version,
    List<String> capabilities = const [],
    this.healthStatus = PipelineHealth.healthy,
    this.healthMessage,
  })  : supportedDomains = List.unmodifiable(supportedDomains),
        capabilities = List.unmodifiable(capabilities) {
    if (pipelineId.trim().isEmpty || version.trim().isEmpty) {
      throw ArgumentError('Pipeline name and version must not be empty');
    }
    if (this.supportedDomains.isEmpty) {
      throw ArgumentError('A pipeline must support at least one domain');
    }
    if (this.supportedDomains.toSet().length != this.supportedDomains.length) {
      throw ArgumentError('Supported domains must be unique');
    }
  }

  final String pipelineId;
  final List<RecognitionDomain> supportedDomains;
  final String version;
  final List<String> capabilities;
  final PipelineHealth healthStatus;
  final String? healthMessage;
}

abstract interface class CommonPipeline {
  PipelineMetadata get metadata;

  Future<UnifiedResult> recognize(PipelineInput input);
}
