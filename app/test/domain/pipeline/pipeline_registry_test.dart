import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/domain/pipeline/pipeline.dart';
import 'package:nexlens/domain/pipeline/pipeline_registry.dart';

class _FixturePipeline implements CommonPipeline {
  _FixturePipeline({
    this.domain = RecognitionDomain.text,
    this.healthStatus = PipelineHealth.healthy,
    this.returnDomain,
  });

  final RecognitionDomain domain;
  final PipelineHealth healthStatus;
  final RecognitionDomain? returnDomain;

  @override
  late final PipelineMetadata metadata = PipelineMetadata(
    pipelineId: 'fixture',
    supportedDomains: [domain],
    version: '1.0',
    capabilities: const ['fixture recognition'],
    healthStatus: healthStatus,
    healthMessage: healthStatus == PipelineHealth.unavailable
        ? 'Fixture service stopped'
        : null,
  );

  @override
  Future<UnifiedResult> recognize(PipelineInput input) async => UnifiedResult(
        domain: returnDomain ?? domain,
        label: 'fixture result',
        confidence: 1,
        dataSource: SourceAttribution(
          sourceName: 'Recorded fixture',
          sourceType: 'fixture',
        ),
      );
}

void main() {
  final input = PipelineInput(imageReference: 'fixture.jpg');

  test('pipeline contracts round-trip JSON and retain metadata fields', () {
    final original = UnifiedResult(
      domain: RecognitionDomain.packagedProduct,
      entity: 'fixture-product',
      label: 'Fixture product',
      payload: const {'barcode': '123'},
      confidence: 0.75,
      dataSource: SourceAttribution(
        sourceName: 'Recorded fixture',
        sourceType: 'fixture',
      ),
      tierUsed: 'on_device',
      candidates: const [
        {'label': 'Alternative', 'confidence': 0.25},
      ],
      overlays: const [
        {'text': 'label', 'x': 0.1},
      ],
      actions: const [
        {'type': 'open_details'},
      ],
    );

    final restored = UnifiedResult.fromJson(original.toJson());
    final inputRestored = PipelineInput.fromJson(input.toJson());

    expect(restored.confidence, 0.75);
    expect(restored.dataSource?.sourceName, 'Recorded fixture');
    expect(restored.tierUsed, 'on_device');
    expect(restored.candidates, hasLength(1));
    expect(restored.overlays, hasLength(1));
    expect(restored.actions, hasLength(1));
    expect(inputRestored.imageReference, input.imageReference);
  });

  test('pipeline contracts serialize context and unresolved results', () {
    final context = ContextEnvelope(
      sceneImageReference: 'scene.jpg',
      crops: [ImageCrop(reference: 'crop.jpg')],
      textContext: 'visible text',
      audioContext: 'spoken context',
      qualityScore: 0.8,
      metadata: const {'interface': 'I1'},
    );
    final restoredContext = ContextEnvelope.fromJson(context.toJson());
    final unresolved = UnifiedResult(
      confidence: 0.2,
      unresolved: true,
      uncertainty: 0.8,
      warnings: const ['Needs user input'],
    );
    final restoredResult = UnifiedResult.fromJson(unresolved.toJson());

    expect(restoredContext.sceneImageReference, 'scene.jpg');
    expect(restoredContext.crops.single.reference, 'crop.jpg');
    expect(restoredContext.qualityScore, 0.8);
    expect(restoredContext.metadata['interface'], 'I1');
    expect(restoredResult.unresolved, isTrue);
    expect(restoredResult.domain, isNull);
    expect(restoredResult.warnings, ['Needs user input']);
  });

  test('confidence is constrained to the calibrated [0, 1] range', () {
    for (final invalidConfidence in [-0.01, 1.01]) {
      expect(
        () => UnifiedResult(
          domain: RecognitionDomain.text,
          confidence: invalidConfidence,
          dataSource: SourceAttribution(
            sourceName: 'Fixture',
            sourceType: 'fixture',
          ),
        ),
        throwsArgumentError,
      );
    }
  });

  test('pipeline input must contain an image or crop', () {
    expect(() => PipelineInput(), throwsArgumentError);
    expect(
      () => PipelineInput(
        crops: [ImageCrop(reference: 'crop.jpg')],
      ),
      returnsNormally,
    );
  });

  test('resolved results require a domain and source attribution', () {
    expect(
      () => UnifiedResult(confidence: 0.5),
      throwsArgumentError,
    );
    expect(
      () => UnifiedResult(domain: RecognitionDomain.text, confidence: 0.5),
      throwsArgumentError,
    );
  });

  test('contracts reject malformed inputs and out-of-range quality', () {
    expect(
      () => RecognitionDomain.fromJson('unknown'),
      throwsFormatException,
    );
    expect(
      () => ImageCrop(reference: ' '),
      throwsArgumentError,
    );
    expect(
      () => ImageCrop.fromJson({'reference': 1}),
      throwsFormatException,
    );
    expect(
      ImageCrop.fromJson({
        'reference': 'crop.jpg',
        'bounding_box': [0.1, 0.2, 0.8, 0.9],
      }).boundingBox,
      [0.1, 0.2, 0.8, 0.9],
    );
    expect(
      () => ContextEnvelope(qualityScore: 1.1),
      throwsArgumentError,
    );
    expect(
      () => ContextEnvelope.fromJson({'crops': 'not-a-list'}),
      throwsFormatException,
    );
    expect(
      () => PipelineInput.fromJson({
        'image_reference': 'scene.jpg',
        'crops': 'not-a-list',
      }),
      throwsFormatException,
    );
    expect(
      () => SourceAttribution.fromJson({'source_name': 1}),
      throwsFormatException,
    );
    expect(
      () => UnifiedResult.fromJson({'confidence': 'high'}),
      throwsFormatException,
    );
    expect(
      () => UnifiedResult(
        domain: RecognitionDomain.text,
        confidence: 0.5,
        unresolved: true,
        dataSource: SourceAttribution(
          sourceName: 'Fixture',
          sourceType: 'fixture',
        ),
      ),
      throwsArgumentError,
    );
  });

  test('pipeline metadata requires unique domains and valid identifiers', () {
    expect(
      () => PipelineMetadata(
        pipelineId: 'fixture',
        supportedDomains: const [],
        version: '1.0',
      ),
      throwsArgumentError,
    );
    expect(
      () => PipelineMetadata(
        pipelineId: 'fixture',
        supportedDomains: [
          RecognitionDomain.text,
          RecognitionDomain.text,
        ],
        version: '1.0',
      ),
      throwsArgumentError,
    );
    expect(
      () => PipelineMetadata(
        pipelineId: ' ',
        supportedDomains: [RecognitionDomain.text],
        version: '1.0',
      ),
      throwsArgumentError,
    );
  });

  test('JSON parsing rejects malformed nested values', () {
    expect(
      () => ImageCrop.fromJson({
        'reference': 'crop.jpg',
        'bounding_box': ['invalid'],
      }),
      throwsFormatException,
    );
    expect(
      () => ContextEnvelope.fromJson({'metadata': []}),
      throwsFormatException,
    );
    expect(
      () => ContextEnvelope.fromJson({
        'crops': [1],
      }),
      throwsFormatException,
    );
    expect(
      () => UnifiedResult.fromJson({
        'domain': 'text',
        'confidence': 0.9,
        'payload': <Object, Object?>{1: 'invalid key'},
      }),
      throwsFormatException,
    );
    expect(
      () => UnifiedResult.fromJson({
        'domain': 'text',
        'entity': 1,
        'confidence': 0.9,
      }),
      throwsFormatException,
    );
    expect(
      () => UnifiedResult.fromJson({
        'domain': 'text',
        'confidence': 0.9,
        'data_source': {
          'source_name': 'Fixture',
          'source_type': 'fixture',
        },
        'warnings': [1],
      }),
      throwsFormatException,
    );
    expect(
      () => UnifiedResult.fromJson({
        'domain': 'text',
        'confidence': 0.9,
        'uncertainty': 'high',
      }),
      throwsFormatException,
    );
  });

  test(
    'registry prevents duplicate domain/name entries and resolves domains',
    () {
      final registry = PipelineRegistry();
      final pipeline = _FixturePipeline();
      registry.register(pipeline);

      expect(registry.getByDomain(RecognitionDomain.text, 'fixture'), pipeline);
      expect(registry.get('fixture'), pipeline);
      expect(registry.getForDomain(RecognitionDomain.text), [pipeline]);
      expect(registry.listPipelines(), hasLength(1));
      expect(
        () => registry.register(_FixturePipeline()),
        throwsStateError,
      );
      expect(
        () => registry.getByDomain(RecognitionDomain.equation, 'fixture'),
        throwsStateError,
      );
      expect(() => registry.get('unknown'), throwsStateError);
    },
  );

  test('same name can be registered independently for another domain', () {
    final registry = PipelineRegistry();
    final textPipeline = _FixturePipeline();
    final equationPipeline =
        _FixturePipeline(domain: RecognitionDomain.equation);
    registry.register(textPipeline);
    registry.register(equationPipeline);

    expect(
      registry.getByDomain(RecognitionDomain.text, 'fixture'),
      textPipeline,
    );
    expect(
      registry.getByDomain(RecognitionDomain.equation, 'fixture'),
      equationPipeline,
    );
    expect(() => registry.get('fixture'), throwsStateError);
  });

  test('registry can register one supported domain only', () {
    final registry = PipelineRegistry();
    final pipeline = _FixturePipeline();

    registry.register(pipeline, domain: RecognitionDomain.text);

    expect(registry.getForDomain(RecognitionDomain.text), [pipeline]);
    expect(registry.getForDomain(RecognitionDomain.equation), isEmpty);
    expect(
      () => registry.register(pipeline, domain: RecognitionDomain.equation),
      throwsArgumentError,
    );
  });

  test('registry dynamically executes a healthy pipeline', () async {
    final registry = PipelineRegistry();
    registry.register(_FixturePipeline());

    final result = await registry.execute(
      RecognitionDomain.text,
      'fixture',
      input,
    );

    expect(result.domain, RecognitionDomain.text);
    expect(result.confidence, 1);
  });

  test('registry does not execute unavailable pipelines', () async {
    final registry = PipelineRegistry();
    registry.register(
      _FixturePipeline(healthStatus: PipelineHealth.unavailable),
    );

    await expectLater(
      registry.execute(RecognitionDomain.text, 'fixture', input),
      throwsStateError,
    );
  });

  test('registry rejects a result for a different domain', () async {
    final registry = PipelineRegistry();
    registry.register(
      _FixturePipeline(returnDomain: RecognitionDomain.equation),
    );

    await expectLater(
      registry.execute(RecognitionDomain.text, 'fixture', input),
      throwsStateError,
    );
  });
}
