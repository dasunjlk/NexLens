import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';

void main() {
  group('RouterOutput v1 contract', () {
    test('round-trips shared backend JSON fixtures', () {
      final fixtureFile = File(
        '../backend/tests/fixtures/router_output_v1.json',
      );
      final fixtures =
          jsonDecode(fixtureFile.readAsStringSync()) as Map<String, Object?>;

      for (final key in [
        'resolved_single',
        'resolved_multi_label',
        'unresolved_low_confidence',
      ]) {
        final raw = fixtures[key]! as Map<String, Object?>;
        final parsed = RouterOutput.fromJson(raw);
        final roundTripped = RouterOutput.fromJson(parsed.toJson());

        expect(roundTripped.strategy, parsed.strategy);
        expect(roundTripped.selectedDomains, parsed.selectedDomains);
        expect(roundTripped.unresolved, parsed.unresolved);
        expect(
          roundTripped.generalDescriptionFallback,
          parsed.generalDescriptionFallback,
        );
        expect(roundTripped.threshold, parsed.threshold);
        expect(roundTripped.candidates.length, parsed.candidates.length);
      }
    });

    test('sorts candidates descending and populates selectedDomains', () {
      final output = RouterOutput(
        strategy: RouterStrategy.visionClassifier,
        threshold: 0.6,
        candidates: [
          RouterCandidate(domain: RecognitionDomain.equation, confidence: 0.72),
          RouterCandidate(domain: RecognitionDomain.text, confidence: 0.91),
          RouterCandidate(
            domain: RecognitionDomain.preparedFood,
            confidence: 0.45,
          ),
        ],
      );

      expect(output.unresolved, isFalse);
      expect(output.candidates.first.domain, RecognitionDomain.text);
      expect(output.selectedDomains, [
        RecognitionDomain.text,
        RecognitionDomain.equation,
      ]);
    });

    test('marks empty or below-threshold outputs unresolved', () {
      final emptyOutput = RouterOutput(threshold: 0.5);
      expect(emptyOutput.unresolved, isTrue);
      expect(emptyOutput.selectedDomains, isEmpty);

      final lowOutput = RouterOutput(
        threshold: 0.8,
        candidates: [
          RouterCandidate(
            domain: RecognitionDomain.packagedProduct,
            confidence: 0.6,
          ),
        ],
      );
      expect(lowOutput.unresolved, isTrue);
      expect(lowOutput.selectedDomains, isEmpty);
      expect(lowOutput.generalDescriptionFallback, isTrue);
    });

    test('rejects duplicate domains and invalid confidence/latency', () {
      expect(
        () => RouterOutput(
          candidates: [
            RouterCandidate(domain: RecognitionDomain.text, confidence: 0.8),
            RouterCandidate(domain: RecognitionDomain.text, confidence: 0.4),
          ],
        ),
        throwsArgumentError,
      );

      expect(
        () => RouterCandidate(domain: RecognitionDomain.text, confidence: 1.05),
        throwsArgumentError,
      );

      expect(() => RouterOutput(latencyMs: -1), throwsArgumentError);
    });
  });
}
