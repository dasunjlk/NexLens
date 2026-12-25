import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/product/barcode/models/barcode_results.dart';
import 'package:nexlens/features/product/barcode/services/barcode_decoder_service.dart';
import 'package:nexlens/features/router/deterministic_prefilter_router.dart';
import 'package:nexlens/features/router/prefilter_config.dart';
import 'package:nexlens/features/router/router_strategy.dart';
import 'package:nexlens/features/text/ocr/models/ocr_result.dart';
import 'package:nexlens/features/text/ocr/services/on_device_ocr_service.dart';

class _FakeBarcodeDecoderService implements BarcodeDecoderService {
  _FakeBarcodeDecoderService({
    this.results = const [],
    this.shouldThrow = false,
  });

  final List<BarcodeResult> results;
  final bool shouldThrow;

  @override
  BarcodeScanner get scanner => throw UnimplementedError();

  @override
  Future<List<BarcodeResult>> decode(InputImage image) async {
    if (shouldThrow) {
      throw Exception('barcode scanner failure');
    }
    return results;
  }

  @override
  Future<void> dispose() async {}
}

class _FakeOnDeviceOCRService implements OnDeviceOCRService {
  _FakeOnDeviceOCRService({OCRResult? result, this.shouldThrow = false})
    : result = result ?? OCRResult.empty();

  final OCRResult result;
  final bool shouldThrow;

  @override
  Future<OCRResult> recognizeText(String imagePath) async {
    if (shouldThrow) {
      throw const OnDeviceOCRException('ocr failure');
    }
    return result;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  final sampleInput = PipelineInput(imageReference: '/tmp/sample_capture.jpg');

  group('DeterministicPrefilterRouter', () {
    test(
      'resolves packaged_product when a valid barcode is detected',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(
            results: [
              BarcodeResult(
                value: '4006381333931',
                format: 'ean13',
                isValid: true,
              ),
            ],
          ),
          ocrService: _FakeOnDeviceOCRService(),
        );

        final output = await router.route(sampleInput);

        expect(output.strategy, RouterStrategy.deterministicPrefilter);
        expect(output.unresolved, isFalse);
        expect(output.selectedDomains, [RecognitionDomain.packagedProduct]);
        expect(output.candidates.single.confidence, 0.95);
        expect(output.candidates.single.rationale, 'valid_barcode:ean13');
        expect(output.modelVersion, 'prefilter-v1');
        expect(output.latencyMs, isNotNull);
        expect(output.latencyMs!, greaterThanOrEqualTo(0.0));
      },
    );

    test(
      'returns unresolved when only an invalid barcode is detected',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(
            results: [
              BarcodeResult(value: '12345', format: 'code128', isValid: false),
            ],
          ),
          ocrService: _FakeOnDeviceOCRService(),
        );

        final output = await router.route(sampleInput);

        expect(output.unresolved, isTrue);
        expect(output.selectedDomains, isEmpty);
        expect(output.generalDescriptionFallback, isTrue);
        expect(
          output.candidates.single.domain,
          RecognitionDomain.packagedProduct,
        );
        expect(output.candidates.single.confidence, 0.35);
      },
    );

    test('resolves text when OCR detects sufficient prose', () async {
      final router = DeterministicPrefilterRouter(
        barcodeDecoder: _FakeBarcodeDecoderService(),
        ocrService: _FakeOnDeviceOCRService(
          result: OCRResult(
            text: 'The quick brown fox jumps over the lazy dog.',
            blocks: ['The quick brown fox jumps over the lazy dog.'],
          ),
        ),
      );

      final output = await router.route(sampleInput);

      expect(output.unresolved, isFalse);
      expect(output.selectedDomains, [RecognitionDomain.text]);
      expect(output.candidates.single.confidence, 0.85);
      expect(output.candidates.single.rationale, 'ocr_text_detected');
    });

    test(
      'resolves equation when OCR text has high math-symbol density',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(),
          ocrService: _FakeOnDeviceOCRService(
            result: OCRResult(text: '2x + 3 = 11', blocks: ['2x + 3 = 11']),
          ),
        );

        final output = await router.route(sampleInput);

        expect(output.unresolved, isFalse);
        expect(output.selectedDomains, [RecognitionDomain.equation]);
        expect(output.candidates.single.confidence, 0.70);
        expect(output.candidates.single.rationale, 'ocr_math_symbols');
      },
    );

    test(
      'supports multi-label output when valid barcode and text coexist',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(
            results: [
              BarcodeResult(
                value: '012345678905',
                format: 'upca',
                isValid: true,
              ),
            ],
          ),
          ocrService: _FakeOnDeviceOCRService(
            result: OCRResult(
              text: 'Nutrition Facts Serving Size 1 cup',
              blocks: ['Nutrition Facts Serving Size 1 cup'],
            ),
          ),
        );

        final output = await router.route(sampleInput);

        expect(output.unresolved, isFalse);
        expect(output.selectedDomains, [
          RecognitionDomain.packagedProduct,
          RecognitionDomain.text,
        ]);
      },
    );

    test(
      'returns unresolved with empty candidates when no signal found',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(),
          ocrService: _FakeOnDeviceOCRService(),
        );

        final output = await router.route(sampleInput);

        expect(output.unresolved, isTrue);
        expect(output.selectedDomains, isEmpty);
        expect(output.candidates, isEmpty);
        expect(output.generalDescriptionFallback, isTrue);
      },
    );

    test('degrades fail-soft when a detector throws', () async {
      final router = DeterministicPrefilterRouter(
        barcodeDecoder: _FakeBarcodeDecoderService(shouldThrow: true),
        ocrService: _FakeOnDeviceOCRService(
          result: OCRResult(
            text: 'Printed document paragraph',
            blocks: ['Printed document paragraph'],
          ),
        ),
      );

      final output = await router.route(sampleInput);

      expect(output.unresolved, isFalse);
      expect(output.selectedDomains, [RecognitionDomain.text]);

      final ocrFailingRouter = DeterministicPrefilterRouter(
        barcodeDecoder: _FakeBarcodeDecoderService(),
        ocrService: _FakeOnDeviceOCRService(shouldThrow: true),
      );
      final fallbackOutput = await ocrFailingRouter.route(sampleInput);
      expect(fallbackOutput.unresolved, isTrue);
      expect(fallbackOutput.candidates, isEmpty);
    });

    test('registers and routes through RouterStrategyRegistry', () async {
      final registry = RouterStrategyRegistry();
      final router = DeterministicPrefilterRouter(
        barcodeDecoder: _FakeBarcodeDecoderService(),
        ocrService: _FakeOnDeviceOCRService(),
        config: PrefilterConfig(modelVersion: 'prefilter-v1.1'),
      );
      registry.register(router);

      expect(
        registry.listStrategies().single.strategyId,
        'deterministic_prefilter',
      );
      final output = await registry.routeWith(
        'deterministic_prefilter',
        sampleInput,
      );
      expect(output.modelVersion, 'prefilter-v1.1');
    });

    test(
      'routes long algebraic equation strictly to equation (BUG-019)',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(),
          ocrService: _FakeOnDeviceOCRService(
            result: OCRResult(
              text: 'x^2 + 2x + 1 + 3x^3 - 4x^2 + 5x = 0',
              blocks: ['x^2 + 2x + 1 + 3x^3 - 4x^2 + 5x = 0'],
            ),
          ),
        );

        final output = await router.route(sampleInput);

        expect(output.unresolved, isFalse);
        expect(output.selectedDomains, [RecognitionDomain.equation]);
      },
    );

    test(
      'recognizes subtraction and division expressions as equations (BUG-019)',
      () async {
        for (final expr in ['3x - 5', 'x/2']) {
          final router = DeterministicPrefilterRouter(
            barcodeDecoder: _FakeBarcodeDecoderService(),
            ocrService: _FakeOnDeviceOCRService(
              result: OCRResult(text: expr, blocks: [expr]),
            ),
          );

          final output = await router.route(sampleInput);

          expect(output.unresolved, isFalse, reason: expr);
          expect(output.selectedDomains, [
            RecognitionDomain.equation,
          ], reason: expr);
        }
      },
    );

    test(
      'does not over-score short stray OCR block as text (BUG-019)',
      () async {
        final router = DeterministicPrefilterRouter(
          barcodeDecoder: _FakeBarcodeDecoderService(),
          ocrService: _FakeOnDeviceOCRService(
            result: OCRResult(text: 'a|', blocks: ['a|']),
          ),
        );

        final output = await router.route(sampleInput);

        expect(output.unresolved, isTrue);
        expect(output.selectedDomains, isEmpty);
      },
    );
  });
}
