enum RecognitionDomain {
  text('text'),
  packagedProduct('packaged_product'),
  preparedFood('prepared_food'),
  floraFauna('flora_fauna'),
  equation('equation');

  const RecognitionDomain(this.wireValue);

  final String wireValue;

  static RecognitionDomain fromJson(Object? value) {
    for (final domain in RecognitionDomain.values) {
      if (domain.wireValue == value) {
        return domain;
      }
    }
    throw FormatException('Unknown recognition domain: $value');
  }
}

class ImageCrop {
  ImageCrop({required this.reference, this.label, List<double>? boundingBox})
    : boundingBox = boundingBox == null
          ? null
          : List.unmodifiable(boundingBox) {
    if (reference.trim().isEmpty) {
      throw ArgumentError.value(reference, 'reference', 'Must not be empty');
    }
  }

  final String reference;
  final String? label;
  final List<double>? boundingBox;

  Map<String, Object?> toJson() => {
    'reference': reference,
    'label': label,
    'bounding_box': boundingBox,
  };

  factory ImageCrop.fromJson(Map<String, Object?> json) => ImageCrop(
    reference: _requiredString(json['reference'], 'reference'),
    label: _optionalString(json['label'], 'label'),
    boundingBox: _optionalNumberList(json['bounding_box'], 'bounding_box'),
  );
}

class ContextEnvelope {
  ContextEnvelope({
    this.sceneImageReference,
    List<ImageCrop> crops = const [],
    this.textContext,
    this.audioContext,
    this.qualityScore,
    Map<String, Object?> metadata = const {},
  }) : crops = List.unmodifiable(crops),
       metadata = Map.unmodifiable(metadata) {
    final score = qualityScore;
    if (score != null && (!score.isFinite || score < 0 || score > 1)) {
      throw ArgumentError.value(score, 'qualityScore', 'Must be in [0, 1]');
    }
  }

  final String? sceneImageReference;
  final List<ImageCrop> crops;
  final String? textContext;
  final String? audioContext;
  final double? qualityScore;
  final Map<String, Object?> metadata;

  Map<String, Object?> toJson() => {
    'scene_image_reference': sceneImageReference,
    'crops': crops.map((crop) => crop.toJson()).toList(),
    'text_context': textContext,
    'audio_context': audioContext,
    'quality_score': qualityScore,
    'metadata': metadata,
  };

  factory ContextEnvelope.fromJson(Map<String, Object?> json) =>
      ContextEnvelope(
        sceneImageReference: _optionalString(
          json['scene_image_reference'],
          'scene_image_reference',
        ),
        crops: _objectList(
          json['crops'],
          'crops',
        ).map(ImageCrop.fromJson).toList(),
        textContext: _optionalString(json['text_context'], 'text_context'),
        audioContext: _optionalString(json['audio_context'], 'audio_context'),
        qualityScore: _optionalNumber(json['quality_score'], 'quality_score'),
        metadata: json['metadata'] == null
            ? const {}
            : _objectMap(json['metadata'], 'metadata'),
      );
}

class PipelineInput {
  PipelineInput({
    this.imageReference,
    List<ImageCrop> crops = const [],
    ContextEnvelope? context,
  }) : crops = List.unmodifiable(crops),
       context = context ?? ContextEnvelope() {
    final sceneImageReference = this.context.sceneImageReference;
    if ((imageReference?.trim().isEmpty ?? true) &&
        this.crops.isEmpty &&
        (sceneImageReference == null || sceneImageReference.trim().isEmpty) &&
        this.context.crops.isEmpty) {
      throw ArgumentError(
        'Pipeline input must include an image or at least one crop',
      );
    }
  }

  final String? imageReference;
  final List<ImageCrop> crops;
  final ContextEnvelope context;

  Map<String, Object?> toJson() => {
    'image_reference': imageReference,
    'crops': crops.map((crop) => crop.toJson()).toList(),
    'context': context.toJson(),
  };

  factory PipelineInput.fromJson(Map<String, Object?> json) => PipelineInput(
    imageReference: _optionalString(json['image_reference'], 'image_reference'),
    crops: _objectList(json['crops'], 'crops').map(ImageCrop.fromJson).toList(),
    context: json['context'] == null
        ? ContextEnvelope()
        : ContextEnvelope.fromJson(_objectMap(json['context'], 'context')),
  );
}

class SourceAttribution {
  SourceAttribution({
    required this.sourceName,
    required this.sourceType,
    this.reference,
    this.licence,
  }) {
    if (sourceName.trim().isEmpty || sourceType.trim().isEmpty) {
      throw ArgumentError('Source name and type must not be empty');
    }
  }

  final String sourceName;
  final String sourceType;
  final String? reference;
  final String? licence;

  Map<String, Object?> toJson() => {
    'source_name': sourceName,
    'source_type': sourceType,
    'reference': reference,
    'licence': licence,
  };

  factory SourceAttribution.fromJson(Map<String, Object?> json) =>
      SourceAttribution(
        sourceName: _requiredString(json['source_name'], 'source_name'),
        sourceType: _requiredString(json['source_type'], 'source_type'),
        reference: _optionalString(json['reference'], 'reference'),
        licence: _optionalString(json['licence'], 'licence'),
      );
}

class UnifiedResult {
  UnifiedResult({
    this.domain,
    this.entity,
    this.label,
    Map<String, Object?> payload = const {},
    required this.confidence,
    this.dataSource,
    this.tierUsed,
    List<Map<String, Object?>> candidates = const [],
    List<Map<String, Object?>> overlays = const [],
    this.unresolved = false,
    this.uncertainty,
    List<String> warnings = const [],
    List<Map<String, Object?>> actions = const [],
  }) : payload = Map.unmodifiable(payload),
       candidates = _immutableMaps(candidates),
       overlays = _immutableMaps(overlays),
       warnings = List.unmodifiable(warnings),
       actions = _immutableMaps(actions) {
    if (!confidence.isFinite || confidence < 0 || confidence > 1) {
      throw ArgumentError.value(confidence, 'confidence', 'Must be in [0, 1]');
    }
    final uncertaintyValue = uncertainty;
    if (uncertaintyValue != null &&
        (!uncertaintyValue.isFinite ||
            uncertaintyValue < 0 ||
            uncertaintyValue > 1)) {
      throw ArgumentError.value(
        uncertaintyValue,
        'uncertainty',
        'Must be in [0, 1]',
      );
    }
    if (unresolved) {
      if (domain != null) {
        throw ArgumentError('Unresolved results must not specify a domain');
      }
    } else {
      if (domain == null) {
        throw ArgumentError('Resolved results must specify a domain');
      }
      if (dataSource == null) {
        throw ArgumentError('Resolved results must include a data source');
      }
    }
  }

  final RecognitionDomain? domain;
  final String? entity;
  final String? label;
  final Map<String, Object?> payload;
  final double confidence;
  final SourceAttribution? dataSource;
  final String? tierUsed;
  final List<Map<String, Object?>> candidates;
  final List<Map<String, Object?>> overlays;
  final bool unresolved;
  final double? uncertainty;
  final List<String> warnings;
  final List<Map<String, Object?>> actions;

  Map<String, Object?> toJson() => {
    'domain': domain?.wireValue,
    'entity': entity,
    'label': label,
    'payload': payload,
    'confidence': confidence,
    'data_source': dataSource?.toJson(),
    'tier_used': tierUsed,
    'candidates': candidates,
    'overlays': overlays,
    'unresolved': unresolved,
    'uncertainty': uncertainty,
    'warnings': warnings,
    'actions': actions,
  };

  factory UnifiedResult.fromJson(Map<String, Object?> json) {
    final rawDomain = json['domain'];
    final rawSource = json['data_source'];
    return UnifiedResult(
      domain: rawDomain == null ? null : RecognitionDomain.fromJson(rawDomain),
      entity: _optionalString(json['entity'], 'entity'),
      label: _optionalString(json['label'], 'label'),
      payload: json['payload'] == null
          ? const {}
          : _objectMap(json['payload'], 'payload'),
      confidence: _requiredNumber(json['confidence'], 'confidence'),
      dataSource: rawSource == null
          ? null
          : SourceAttribution.fromJson(_objectMap(rawSource, 'data_source')),
      tierUsed: _optionalString(json['tier_used'], 'tier_used'),
      candidates: _objectList(json['candidates'], 'candidates'),
      overlays: _objectList(json['overlays'], 'overlays'),
      unresolved: json['unresolved'] as bool? ?? false,
      uncertainty: _optionalNumber(json['uncertainty'], 'uncertainty'),
      warnings: _stringList(json['warnings'], 'warnings'),
      actions: _objectList(json['actions'], 'actions'),
    );
  }
}

enum RouterStrategy {
  deterministicPrefilter('deterministic_prefilter'),
  visionClassifier('vision_classifier'),
  modelCascade('model_cascade'),
  manualOverride('manual_override');

  const RouterStrategy(this.wireValue);

  final String wireValue;

  static RouterStrategy fromJson(Object? value) {
    for (final strategy in RouterStrategy.values) {
      if (strategy.wireValue == value) {
        return strategy;
      }
    }
    throw FormatException('Unknown router strategy: $value');
  }
}

class RouterCandidate {
  RouterCandidate({
    required this.domain,
    required this.confidence,
    this.label,
    this.rationale,
  }) {
    if (!confidence.isFinite || confidence < 0 || confidence > 1) {
      throw ArgumentError.value(confidence, 'confidence', 'Must be in [0, 1]');
    }
  }

  final RecognitionDomain domain;
  final double confidence;
  final String? label;
  final String? rationale;

  Map<String, Object?> toJson() => {
    'domain': domain.wireValue,
    'confidence': confidence,
    'label': label,
    'rationale': rationale,
  };

  factory RouterCandidate.fromJson(Map<String, Object?> json) =>
      RouterCandidate(
        domain: RecognitionDomain.fromJson(json['domain']),
        confidence: _requiredNumber(json['confidence'], 'confidence'),
        label: _optionalString(json['label'], 'label'),
        rationale: _optionalString(json['rationale'], 'rationale'),
      );
}

class RouterOutput {
  RouterOutput._({
    required this.strategy,
    required this.candidates,
    required this.selectedDomains,
    required this.threshold,
    required this.unresolved,
    required this.generalDescriptionFallback,
    required this.modelVersion,
    required this.latencyMs,
  });

  factory RouterOutput({
    RouterStrategy? strategy,
    List<RouterCandidate> candidates = const [],
    List<RecognitionDomain> selectedDomains = const [],
    double threshold = 0.5,
    bool unresolved = false,
    bool generalDescriptionFallback = true,
    String? modelVersion,
    double? latencyMs,
  }) {
    if (!threshold.isFinite || threshold < 0 || threshold > 1) {
      throw ArgumentError.value(threshold, 'threshold', 'Must be in [0, 1]');
    }
    if (latencyMs != null && (!latencyMs.isFinite || latencyMs < 0)) {
      throw ArgumentError.value(latencyMs, 'latencyMs', 'Must be >= 0');
    }

    final seen = <RecognitionDomain>{};
    for (final candidate in candidates) {
      if (!seen.add(candidate.domain)) {
        throw ArgumentError(
          'Duplicate domain in router candidates: ${candidate.domain.wireValue}',
        );
      }
    }

    final sortedCandidates = List<RouterCandidate>.from(candidates)
      ..sort((a, b) {
        final cmp = b.confidence.compareTo(a.confidence);
        return cmp != 0
            ? cmp
            : a.domain.wireValue.compareTo(b.domain.wireValue);
      });

    final isUnresolved =
        unresolved ||
        sortedCandidates.isEmpty ||
        sortedCandidates.first.confidence < threshold;

    final List<RecognitionDomain> resolvedDomains;
    if (isUnresolved) {
      resolvedDomains = const [];
    } else {
      final passing = sortedCandidates
          .where((candidate) => candidate.confidence >= threshold)
          .map((candidate) => candidate.domain)
          .toList(growable: false);
      if (selectedDomains.isEmpty) {
        resolvedDomains = passing;
      } else {
        final passingSet = passing.toSet();
        final deduped = <RecognitionDomain>[];
        for (final domain in selectedDomains) {
          if (!passingSet.contains(domain)) {
            throw ArgumentError(
              'Selected domain ${domain.wireValue} is below threshold $threshold',
            );
          }
          if (!deduped.contains(domain)) {
            deduped.add(domain);
          }
        }
        resolvedDomains = List.unmodifiable(deduped);
      }
    }

    return RouterOutput._(
      strategy: strategy,
      candidates: List.unmodifiable(sortedCandidates),
      selectedDomains: List.unmodifiable(resolvedDomains),
      threshold: threshold,
      unresolved: isUnresolved,
      generalDescriptionFallback: generalDescriptionFallback,
      modelVersion: modelVersion,
      latencyMs: latencyMs,
    );
  }

  final RouterStrategy? strategy;
  final List<RouterCandidate> candidates;
  final List<RecognitionDomain> selectedDomains;
  final double threshold;
  final bool unresolved;
  final bool generalDescriptionFallback;
  final String? modelVersion;
  final double? latencyMs;

  Map<String, Object?> toJson() => {
    'strategy': strategy?.wireValue,
    'candidates': candidates.map((candidate) => candidate.toJson()).toList(),
    'selected_domains': selectedDomains
        .map((domain) => domain.wireValue)
        .toList(),
    'threshold': threshold,
    'unresolved': unresolved,
    'general_description_fallback': generalDescriptionFallback,
    'model_version': modelVersion,
    'latency_ms': latencyMs,
  };

  factory RouterOutput.fromJson(Map<String, Object?> json) {
    final rawStrategy = json['strategy'];
    final rawSelected = _stringList(
      json['selected_domains'],
      'selected_domains',
    );
    return RouterOutput(
      strategy: rawStrategy == null
          ? null
          : RouterStrategy.fromJson(rawStrategy),
      candidates: _objectList(
        json['candidates'],
        'candidates',
      ).map(RouterCandidate.fromJson).toList(),
      selectedDomains: rawSelected.map(RecognitionDomain.fromJson).toList(),
      threshold: _optionalNumber(json['threshold'], 'threshold') ?? 0.5,
      unresolved: json['unresolved'] as bool? ?? false,
      generalDescriptionFallback:
          json['general_description_fallback'] as bool? ?? true,
      modelVersion: _optionalString(json['model_version'], 'model_version'),
      latencyMs: _optionalNumber(json['latency_ms'], 'latency_ms'),
    );
  }
}

List<Map<String, Object?>> _immutableMaps(List<Map<String, Object?>> values) =>
    List.unmodifiable(
      values.map((value) => Map<String, Object?>.unmodifiable(value)),
    );

Map<String, Object?> _objectMap(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('$field must be an object');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw FormatException('$field keys must be strings');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

List<Map<String, Object?>> _objectList(Object? value, String field) {
  if (value == null) {
    return const [];
  }
  if (value is! List) {
    throw FormatException('$field must be a list');
  }
  return value.map((item) => _objectMap(item, field)).toList(growable: false);
}

List<double>? _optionalNumberList(Object? value, String field) {
  if (value == null) {
    return null;
  }
  if (value is! List || value.any((item) => item is! num)) {
    throw FormatException('$field must be a list of numbers');
  }
  return value.map((item) => (item as num).toDouble()).toList(growable: false);
}

List<String> _stringList(Object? value, String field) {
  if (value == null) {
    return const [];
  }
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException('$field must be a list of strings');
  }
  return value.cast<String>().toList(growable: false);
}

String _requiredString(Object? value, String field) {
  if (value is! String) {
    throw FormatException('$field must be a string');
  }
  return value;
}

String? _optionalString(Object? value, String field) =>
    value == null ? null : _requiredString(value, field);

double _requiredNumber(Object? value, String field) {
  if (value is! num) {
    throw FormatException('$field must be a number');
  }
  return value.toDouble();
}

double? _optionalNumber(Object? value, String field) =>
    value == null ? null : _requiredNumber(value, field);
