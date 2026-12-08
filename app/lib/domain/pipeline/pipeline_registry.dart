import 'contracts.dart';
import 'pipeline.dart';

class PipelineRegistry {
  final Map<(RecognitionDomain, String), CommonPipeline> _pipelines = {};

  void register(CommonPipeline pipeline, {RecognitionDomain? domain}) {
    final metadata = pipeline.metadata;
    if (domain != null && !metadata.supportedDomains.contains(domain)) {
      throw ArgumentError.value(
        domain,
        'domain',
        'Pipeline ${metadata.pipelineId} does not support this domain',
      );
    }
    final domains = domain == null ? metadata.supportedDomains : [domain];
    final duplicate = domains.any(
      (supportedDomain) =>
          _pipelines.containsKey((supportedDomain, metadata.pipelineId)),
    );
    if (duplicate) {
      throw StateError('Pipeline already registered for this domain and name');
    }
    for (final supportedDomain in domains) {
      _pipelines[(supportedDomain, metadata.pipelineId)] = pipeline;
    }
  }

  CommonPipeline get(String pipelineId) {
    final matches = _pipelines.entries
        .where((entry) => entry.key.$2 == pipelineId)
        .map((entry) => entry.value)
        .toSet();
    if (matches.isEmpty) {
      throw StateError('Unknown pipeline: $pipelineId');
    }
    if (matches.length > 1) {
      throw StateError(
        'Pipeline name is ambiguous across domains: $pipelineId',
      );
    }
    return matches.single;
  }

  CommonPipeline getByDomain(RecognitionDomain domain, String name) {
    final pipeline = _pipelines[(domain, name)];
    if (pipeline == null) {
      throw StateError('Unknown pipeline for ${domain.wireValue}: $name');
    }
    return pipeline;
  }

  List<CommonPipeline> getForDomain(RecognitionDomain domain) {
    final pipelines = _pipelines.entries
        .where((entry) => entry.key.$1 == domain)
        .map((entry) => entry.value)
        .toSet();
    return List.unmodifiable(pipelines);
  }

  List<PipelineMetadata> listPipelines() {
    final pipelines = _pipelines.values.toSet();
    return List.unmodifiable(pipelines.map((pipeline) => pipeline.metadata));
  }

  Future<UnifiedResult> execute(
    RecognitionDomain domain,
    String name,
    PipelineInput input,
  ) async {
    final pipeline = getByDomain(domain, name);
    final metadata = pipeline.metadata;
    if (metadata.healthStatus == PipelineHealth.unavailable) {
      final detail = metadata.healthMessage == null
          ? ''
          : ': ${metadata.healthMessage}';
      throw StateError('Pipeline $name is unavailable$detail');
    }
    final result = await pipeline.recognize(input);
    final resultDomain = result.domain;
    if (resultDomain != null && resultDomain != domain) {
      throw StateError(
        'Pipeline $name returned ${resultDomain.wireValue} '
        'for requested domain ${domain.wireValue}',
      );
    }
    return result;
  }
}
