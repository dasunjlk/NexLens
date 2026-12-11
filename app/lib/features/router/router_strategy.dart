import '../../domain/pipeline/contracts.dart';

/// Descriptive metadata for a registered domain-routing strategy (SRS FR-29).
class RouterStrategyMetadata {
  const RouterStrategyMetadata({
    required this.strategyId,
    required this.strategyType,
    required this.version,
    this.description,
  });

  final String strategyId;
  final RouterStrategy strategyType;
  final String version;
  final String? description;
}

/// Abstract contract implemented by every domain router strategy (T022/T023).
abstract class BaseRouterStrategy {
  RouterStrategyMetadata get metadata;

  Future<RouterOutput> route(
    PipelineInput pipelineInput, {
    double threshold = 0.5,
  });
}

/// In-memory registry for interchangeable domain-routing strategies.
class RouterStrategyRegistry {
  final Map<String, BaseRouterStrategy> _strategies = {};

  void register(BaseRouterStrategy strategy) {
    final strategyId = strategy.metadata.strategyId;
    if (strategyId.trim().isEmpty) {
      throw ArgumentError.value(
        strategyId,
        'strategyId',
        'Strategy ID must not be empty',
      );
    }
    if (_strategies.containsKey(strategyId)) {
      throw StateError('Router strategy already registered: $strategyId');
    }
    _strategies[strategyId] = strategy;
  }

  BaseRouterStrategy get(String strategyId) {
    final strategy = _strategies[strategyId];
    if (strategy == null) {
      throw StateError('Unknown router strategy: $strategyId');
    }
    return strategy;
  }

  List<RouterStrategyMetadata> listStrategies() =>
      List.unmodifiable(_strategies.values.map((s) => s.metadata));

  Future<RouterOutput> routeWith(
    String strategyId,
    PipelineInput pipelineInput, {
    double threshold = 0.5,
  }) {
    final strategy = get(strategyId);
    return strategy.route(pipelineInput, threshold: threshold);
  }
}
