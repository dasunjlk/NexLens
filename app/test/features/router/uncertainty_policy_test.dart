import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';

void main() {
  group('UncertaintyPolicy', () {
    test('matches shared backend JSON fixtures', () {
      final fixtureFile = File(
        '../backend/tests/fixtures/uncertainty_policy_cases.json',
      );
      final cases =
          jsonDecode(fixtureFile.readAsStringSync()) as Map<String, Object?>;

      for (final entry in cases.entries) {
        final raw = entry.value! as Map<String, Object?>;
        final threshold = (raw['threshold']! as num).toDouble();
        final minMargin = (raw['min_margin']! as num).toDouble();
        final policy = UncertaintyPolicy(
          config: UncertaintyPolicyConfig(
            defaultThreshold: threshold,
            minMargin: minMargin,
          ),
        );

        final rawCandidates = raw['candidates']! as List<Object?>;
        final routerOutput = RouterOutput(
          strategy: RouterStrategy.fromJson(raw['strategy']),
          threshold: threshold,
          candidates: rawCandidates
              .map((c) => RouterCandidate.fromJson(c! as Map<String, Object?>))
              .toList(),
          latencyMs: 14.2,
        );

        final decision = policy.evaluate(routerOutput, costUsd: 0.0002);

        expect(
          decision.action.wireValue,
          raw['expected_action'],
          reason: entry.key,
        );
        expect(
          decision.routerOutput.unresolved,
          raw['expected_unresolved'],
          reason: entry.key,
        );
        expect(
          decision.routerOutput.selectedDomains
              .map((d) => d.wireValue)
              .toList(),
          raw['expected_selected_domains'],
          reason: entry.key,
        );
        expect(
          decision.promptCandidates.map((c) => c.domain.wireValue).toList(),
          raw['expected_prompt_domains'],
          reason: entry.key,
        );
        expect(decision.reason, raw['expected_reason'], reason: entry.key);
        expect(decision.log.overridden, isFalse);
        expect(decision.log.costUsd, 0.0002);
      }
    });

    test('resolves per-strategy and explicit thresholds', () {
      final policy = UncertaintyPolicy(
        config: UncertaintyPolicyConfig(
          defaultThreshold: 0.5,
          strategyThresholds: {
            RouterStrategy.deterministicPrefilter: 0.8,
            RouterStrategy.visionClassifier: 0.65,
          },
        ),
      );

      expect(
        policy.resolveThreshold(
          strategy: RouterStrategy.deterministicPrefilter,
        ),
        0.8,
      );
      expect(
        policy.resolveThreshold(strategy: RouterStrategy.visionClassifier),
        0.65,
      );
      expect(
        policy.resolveThreshold(strategy: RouterStrategy.modelCascade),
        0.5,
      );
      expect(
        policy.resolveThreshold(
          strategy: RouterStrategy.visionClassifier,
          explicitThreshold: 0.9,
        ),
        0.9,
      );
    });

    test('caps prompt candidates and records manual override', () {
      final policy = UncertaintyPolicy(
        config: UncertaintyPolicyConfig(
          defaultThreshold: 0.7,
          maxPromptCandidates: 2,
        ),
      );
      final routerOutput = RouterOutput(
        strategy: RouterStrategy.visionClassifier,
        candidates: [
          RouterCandidate(domain: RecognitionDomain.text, confidence: 0.55),
          RouterCandidate(domain: RecognitionDomain.equation, confidence: 0.45),
          RouterCandidate(
            domain: RecognitionDomain.preparedFood,
            confidence: 0.30,
          ),
        ],
      );

      final askDecision = policy.evaluate(routerOutput);
      expect(askDecision.action, RoutingAction.askUser);
      expect(askDecision.promptCandidates.map((c) => c.domain).toList(), [
        RecognitionDomain.text,
        RecognitionDomain.equation,
      ]);

      final overrideDecision = policy.applyManualOverride(
        RecognitionDomain.equation,
        latencyMs: 5.0,
      );
      expect(overrideDecision.action, RoutingAction.autoDispatch);
      expect(
        overrideDecision.routerOutput.strategy,
        RouterStrategy.manualOverride,
      );
      expect(overrideDecision.routerOutput.selectedDomains, [
        RecognitionDomain.equation,
      ]);
      expect(overrideDecision.routerOutput.unresolved, isFalse);
      expect(overrideDecision.log.overridden, isTrue);
    });
  });
}
