import '../../domain/pipeline/contracts.dart';

/// Action produced by [UncertaintyPolicy] for the recognition flow (T032/T034).
enum RoutingAction {
  autoDispatch('auto_dispatch'),
  askUser('ask_user'),
  generalDescriptionOnly('general_description_only');

  const RoutingAction(this.wireValue);

  final String wireValue;
}

/// Externalized thresholds and fallback rules for [UncertaintyPolicy].
class UncertaintyPolicyConfig {
  UncertaintyPolicyConfig({
    this.defaultThreshold = 0.5,
    Map<RouterStrategy, double> strategyThresholds = const {},
    this.minMargin = 0.0,
    this.maxPromptCandidates = 3,
    this.allowGeneralFallback = true,
  }) : strategyThresholds = Map.unmodifiable(strategyThresholds) {
    _validateUnitInterval(defaultThreshold, 'defaultThreshold');
    _validateUnitInterval(minMargin, 'minMargin');
    for (final entry in this.strategyThresholds.entries) {
      _validateUnitInterval(entry.value, 'strategyThresholds[${entry.key}]');
    }
    if (maxPromptCandidates < 1 || maxPromptCandidates > 5) {
      throw ArgumentError.value(
        maxPromptCandidates,
        'maxPromptCandidates',
        'Must be in [1, 5]',
      );
    }
  }

  final double defaultThreshold;
  final Map<RouterStrategy, double> strategyThresholds;
  final double minMargin;
  final int maxPromptCandidates;
  final bool allowGeneralFallback;

  static void _validateUnitInterval(double value, String name) {
    if (!value.isFinite || value < 0.0 || value > 1.0) {
      throw ArgumentError.value(value, name, 'Must be in [0.0, 1.0]');
    }
  }
}

/// Structured local evaluation record for a routing decision (design.md §5.3).
class RoutingDecisionLog {
  RoutingDecisionLog({
    this.strategy,
    this.topConfidence,
    required this.threshold,
    required this.action,
    List<RecognitionDomain> selectedDomains = const [],
    this.overridden = false,
    this.latencyMs,
    this.costUsd,
  }) : selectedDomains = List.unmodifiable(selectedDomains);

  final RouterStrategy? strategy;
  final double? topConfidence;
  final double threshold;
  final RoutingAction action;
  final List<RecognitionDomain> selectedDomains;
  final bool overridden;
  final double? latencyMs;
  final double? costUsd;
}

/// Policy evaluation result consumed by T032 recognition flow and T034 UI.
class UncertaintyDecision {
  UncertaintyDecision({
    required this.action,
    required this.routerOutput,
    List<RouterCandidate> promptCandidates = const [],
    this.generalDescriptionFallback = true,
    required this.reason,
    required this.log,
  }) : promptCandidates = List.unmodifiable(promptCandidates);

  final RoutingAction action;
  final RouterOutput routerOutput;
  final List<RouterCandidate> promptCandidates;
  final bool generalDescriptionFallback;
  final String reason;
  final RoutingDecisionLog log;
}

/// Evaluates [RouterOutput] against thresholds and ambiguity rules (T024).
class UncertaintyPolicy {
  UncertaintyPolicy({UncertaintyPolicyConfig? config})
    : config = config ?? UncertaintyPolicyConfig();

  final UncertaintyPolicyConfig config;

  double resolveThreshold({
    RouterStrategy? strategy,
    double? explicitThreshold,
  }) {
    if (explicitThreshold != null) {
      return explicitThreshold;
    }
    if (strategy != null && config.strategyThresholds.containsKey(strategy)) {
      return config.strategyThresholds[strategy]!;
    }
    return config.defaultThreshold;
  }

  UncertaintyDecision evaluate(
    RouterOutput routerOutput, {
    double? thresholdOverride,
    double? costUsd,
  }) {
    final threshold = resolveThreshold(
      strategy: routerOutput.strategy,
      explicitThreshold: thresholdOverride,
    );
    final candidates = routerOutput.candidates;
    final topConfidence = candidates.isEmpty
        ? null
        : candidates.first.confidence;

    if (candidates.isEmpty) {
      final updatedOutput = RouterOutput(
        strategy: routerOutput.strategy,
        candidates: const [],
        selectedDomains: const [],
        threshold: threshold,
        unresolved: true,
        generalDescriptionFallback: config.allowGeneralFallback,
        modelVersion: routerOutput.modelVersion,
        latencyMs: routerOutput.latencyMs,
      );
      return UncertaintyDecision(
        action: RoutingAction.generalDescriptionOnly,
        routerOutput: updatedOutput,
        promptCandidates: const [],
        generalDescriptionFallback: config.allowGeneralFallback,
        reason: 'no_candidates',
        log: RoutingDecisionLog(
          strategy: routerOutput.strategy,
          topConfidence: null,
          threshold: threshold,
          action: RoutingAction.generalDescriptionOnly,
          selectedDomains: const [],
          overridden: false,
          latencyMs: routerOutput.latencyMs,
          costUsd: costUsd,
        ),
      );
    }

    final belowThreshold = candidates.first.confidence < threshold;
    final narrowMargin =
        config.minMargin > 0.0 &&
        candidates.length >= 2 &&
        (candidates[0].confidence - candidates[1].confidence) <
            config.minMargin;

    if (belowThreshold || narrowMargin) {
      final reason = belowThreshold ? 'below_threshold' : 'ambiguous_margin';
      final promptCandidates = candidates
          .take(config.maxPromptCandidates)
          .toList(growable: false);
      final updatedOutput = RouterOutput(
        strategy: routerOutput.strategy,
        candidates: candidates,
        selectedDomains: const [],
        threshold: threshold,
        unresolved: true,
        generalDescriptionFallback: config.allowGeneralFallback,
        modelVersion: routerOutput.modelVersion,
        latencyMs: routerOutput.latencyMs,
      );
      return UncertaintyDecision(
        action: RoutingAction.askUser,
        routerOutput: updatedOutput,
        promptCandidates: promptCandidates,
        generalDescriptionFallback: config.allowGeneralFallback,
        reason: reason,
        log: RoutingDecisionLog(
          strategy: routerOutput.strategy,
          topConfidence: topConfidence,
          threshold: threshold,
          action: RoutingAction.askUser,
          selectedDomains: const [],
          overridden: false,
          latencyMs: routerOutput.latencyMs,
          costUsd: costUsd,
        ),
      );
    }

    final updatedOutput = RouterOutput(
      strategy: routerOutput.strategy,
      candidates: candidates,
      threshold: threshold,
      unresolved: false,
      generalDescriptionFallback: config.allowGeneralFallback,
      modelVersion: routerOutput.modelVersion,
      latencyMs: routerOutput.latencyMs,
    );
    return UncertaintyDecision(
      action: RoutingAction.autoDispatch,
      routerOutput: updatedOutput,
      promptCandidates: const [],
      generalDescriptionFallback: config.allowGeneralFallback,
      reason: 'above_threshold',
      log: RoutingDecisionLog(
        strategy: routerOutput.strategy,
        topConfidence: topConfidence,
        threshold: threshold,
        action: RoutingAction.autoDispatch,
        selectedDomains: updatedOutput.selectedDomains,
        overridden: false,
        latencyMs: routerOutput.latencyMs,
        costUsd: costUsd,
      ),
    );
  }

  UncertaintyDecision applyManualOverride(
    RecognitionDomain chosenDomain, {
    double? latencyMs,
    double? costUsd,
  }) {
    final overrideOutput = RouterOutput(
      strategy: RouterStrategy.manualOverride,
      candidates: [
        RouterCandidate(
          domain: chosenDomain,
          confidence: 1.0,
          rationale: 'user_selected',
        ),
      ],
      selectedDomains: [chosenDomain],
      threshold: config.defaultThreshold,
      unresolved: false,
      generalDescriptionFallback: config.allowGeneralFallback,
      modelVersion: 'manual-override-v1',
      latencyMs: latencyMs,
    );
    return UncertaintyDecision(
      action: RoutingAction.autoDispatch,
      routerOutput: overrideOutput,
      promptCandidates: const [],
      generalDescriptionFallback: config.allowGeneralFallback,
      reason: 'manual_override',
      log: RoutingDecisionLog(
        strategy: RouterStrategy.manualOverride,
        topConfidence: 1.0,
        threshold: config.defaultThreshold,
        action: RoutingAction.autoDispatch,
        selectedDomains: [chosenDomain],
        overridden: true,
        latencyMs: latencyMs,
        costUsd: costUsd,
      ),
    );
  }
}
