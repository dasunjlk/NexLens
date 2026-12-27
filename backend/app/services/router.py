"""Common router strategy interface and registry (SRS FR-29, IR-40)."""

from abc import ABC, abstractmethod

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.contracts import PipelineInput, RouterOutput, RouterStrategy


class RouterStrategyMetadata(BaseModel):
    """Descriptive metadata for a registered domain-routing strategy."""

    model_config = ConfigDict(extra="forbid")

    strategy_id: str = Field(min_length=1)
    strategy_type: RouterStrategy
    version: str = Field(min_length=1)
    description: str | None = None


class BaseRouterStrategy(ABC):
    """Abstract contract implemented by every domain router strategy (T022/T023)."""

    @property
    @abstractmethod
    def metadata(self) -> RouterStrategyMetadata:
        """Return immutable metadata describing this routing strategy."""

    @abstractmethod
    def route(
        self,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        """Score domains for pipeline_input and return a RouterOutput v1."""


class RouterStrategyRegistry:
    """In-memory registry for interchangeable domain-routing strategies."""

    def __init__(self) -> None:
        self._strategies: dict[str, BaseRouterStrategy] = {}

    def register(self, strategy: BaseRouterStrategy) -> None:
        """Register a strategy by its unique strategy_id."""
        strategy_id = strategy.metadata.strategy_id
        if strategy_id in self._strategies:
            raise ValueError(f"router strategy already registered: {strategy_id}")
        self._strategies[strategy_id] = strategy

    def get(self, strategy_id: str) -> BaseRouterStrategy:
        """Look up a registered strategy by strategy_id."""
        try:
            return self._strategies[strategy_id]
        except KeyError as exc:
            raise KeyError(f"unknown router strategy: {strategy_id}") from exc

    def list_strategies(self) -> list[RouterStrategyMetadata]:
        """Return metadata for all registered routing strategies."""
        return [strategy.metadata for strategy in self._strategies.values()]

    def route_with(
        self,
        strategy_id: str,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        """Execute a registered routing strategy and verify the RouterOutput contract."""
        strategy = self.get(strategy_id)
        output = (
            strategy.route(pipeline_input, threshold=threshold)
            if threshold is not None
            else strategy.route(pipeline_input)
        )
        if not isinstance(output, RouterOutput):
            raise TypeError(f"router strategy {strategy_id!r} must return RouterOutput")
        return output
