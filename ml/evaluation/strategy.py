"""Pluggable routing strategy interface and offline fixture adapter."""

from abc import ABC, abstractmethod
from pathlib import Path

from labelling.schema import DatasetRecord

from evaluation.schemas import PredictionRecord, PredictionSet, StrategyName


class EvalStrategy(ABC):
    """Abstract interface for a routing strategy evaluated by the harness."""

    @property
    @abstractmethod
    def strategy_name(self) -> StrategyName:
        """Identifier of the routing strategy being evaluated."""

    @property
    @abstractmethod
    def model_version(self) -> str:
        """Version tag recorded in the evaluation report (NFR-63)."""

    @abstractmethod
    def predict(self, record: DatasetRecord) -> PredictionRecord:
        """Run or look up a routing prediction for a single dataset record."""

    def predict_batch(self, records: list[DatasetRecord]) -> PredictionSet:
        """Produce a PredictionSet for all provided dataset records."""
        return PredictionSet(
            strategy=self.strategy_name,
            model_version=self.model_version,
            predictions=[self.predict(record) for record in records],
        )


class FixtureStrategy(EvalStrategy):
    """Offline strategy backed by a recorded PredictionSet JSON fixture (FR-116)."""

    def __init__(self, prediction_set: PredictionSet) -> None:
        self._prediction_set = prediction_set
        self._by_image_id: dict[str, PredictionRecord] = {
            pred.image_id: pred for pred in prediction_set.predictions
        }

    @classmethod
    def from_json_file(cls, path: Path) -> "FixtureStrategy":
        """Load a FixtureStrategy from a serialized PredictionSet JSON file."""
        prediction_set = PredictionSet.model_validate_json(
            path.read_text(encoding="utf-8")
        )
        return cls(prediction_set)

    @property
    def strategy_name(self) -> StrategyName:
        return self._prediction_set.strategy

    @property
    def model_version(self) -> str:
        return self._prediction_set.model_version

    def predict(self, record: DatasetRecord) -> PredictionRecord:
        """Return the recorded prediction for record.image_id."""
        if record.image_id not in self._by_image_id:
            raise KeyError(
                f"No prediction found for image_id '{record.image_id}' "
                f"in strategy '{self.strategy_name.value}'"
            )
        return self._by_image_id[record.image_id]
