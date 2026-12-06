"""Pydantic v2 contracts for router evaluation predictions and reports (T009)."""

from datetime import UTC, datetime
from enum import Enum

from pydantic import BaseModel, ConfigDict, Field, model_validator

from labelling.schema import DomainLabel


class StrategyName(str, Enum):
    """Benchmark routing strategies compared in AI/ML §9 and HLD §8.5."""

    VISION_CLASSIFIER = "vision_classifier"
    DETERMINISTIC_PREFILTER = "deterministic_prefilter"
    MANUAL_BASELINE = "manual_baseline"


class ScoredCandidate(BaseModel):
    """Single domain candidate with calibrated confidence."""

    model_config = ConfigDict(extra="forbid")

    domain: DomainLabel
    confidence: float = Field(ge=0.0, le=1.0)


class PredictionRecord(BaseModel):
    """Router prediction, latency, and cost for one evaluation image."""

    model_config = ConfigDict(extra="forbid")

    image_id: str = Field(min_length=1)
    candidates: list[ScoredCandidate] = Field(default_factory=list)
    predicted_domains: list[DomainLabel] = Field(default_factory=list)
    unresolved: bool = False
    latency_ms: float = Field(ge=0.0)
    cost_usd: float = Field(default=0.0, ge=0.0)

    @model_validator(mode="after")
    def validate_prediction(self) -> "PredictionRecord":
        """Sort candidates descending, deduplicate domains, and check unresolved state."""
        self.candidates = sorted(
            self.candidates, key=lambda c: c.confidence, reverse=True
        )
        self.predicted_domains = sorted(
            set(self.predicted_domains), key=lambda d: d.value
        )
        if self.unresolved and self.predicted_domains:
            raise ValueError(
                "unresolved predictions must not specify predicted_domains"
            )
        return self


class PredictionSet(BaseModel):
    """Batch of predictions produced by one routing strategy."""

    model_config = ConfigDict(extra="forbid")

    strategy: StrategyName
    model_version: str = Field(min_length=1)
    predictions: list[PredictionRecord] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_unique_image_ids(self) -> "PredictionSet":
        """Ensure each image_id appears at most once per PredictionSet."""
        seen: set[str] = set()
        for pred in self.predictions:
            if pred.image_id in seen:
                raise ValueError(
                    f"Duplicate image_id in PredictionSet: {pred.image_id}"
                )
            seen.add(pred.image_id)
        return self


class DomainMetrics(BaseModel):
    """Per-domain binary confusion counts and classification metrics."""

    model_config = ConfigDict(extra="forbid")

    domain: DomainLabel
    tp: int = Field(ge=0)
    fp: int = Field(ge=0)
    fn: int = Field(ge=0)
    tn: int = Field(ge=0)
    precision: float = Field(ge=0.0, le=1.0)
    recall: float = Field(ge=0.0, le=1.0)
    f1: float = Field(ge=0.0, le=1.0)
    support: int = Field(ge=0)


class ConfusionMatrix(BaseModel):
    """Square confusion matrix over ordered domain labels plus unresolved."""

    model_config = ConfigDict(extra="forbid")

    labels: list[str]
    matrix: list[list[int]]

    @model_validator(mode="after")
    def validate_square_matrix(self) -> "ConfusionMatrix":
        """Verify matrix dimensions match the ordered label list."""
        n = len(self.labels)
        if len(self.matrix) != n or any(len(row) != n for row in self.matrix):
            raise ValueError(f"ConfusionMatrix must be {n}x{n} to match labels")
        return self


class ThresholdPoint(BaseModel):
    """Evaluation metrics at a single confidence threshold."""

    model_config = ConfigDict(extra="forbid")

    threshold: float = Field(ge=0.0, le=1.0)
    auto_accuracy: float = Field(ge=0.0, le=1.0)
    coverage: float = Field(ge=0.0, le=1.0)
    macro_f1: float = Field(ge=0.0, le=1.0)
    unresolved_rate: float = Field(ge=0.0, le=1.0)


class LatencyStats(BaseModel):
    """End-to-end latency summary in milliseconds (SRS §5.1)."""

    model_config = ConfigDict(extra="forbid")

    mean_ms: float = Field(ge=0.0)
    p50_ms: float = Field(ge=0.0)
    p95_ms: float = Field(ge=0.0)
    min_ms: float = Field(ge=0.0)
    max_ms: float = Field(ge=0.0)


class CostStats(BaseModel):
    """Request cost summary in USD."""

    model_config = ConfigDict(extra="forbid")

    total_usd: float = Field(ge=0.0)
    mean_usd: float = Field(ge=0.0)


class EvaluationReport(BaseModel):
    """Complete evaluation report for one routing strategy (SRS FR-113-115)."""

    model_config = ConfigDict(extra="forbid")

    strategy: StrategyName
    model_version: str = Field(min_length=1)
    evaluated_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
    total_records: int = Field(ge=0)
    labelable_domain_records: int = Field(ge=0)
    excluded_unlabelable: int = Field(ge=0)
    general_fallback_records: int = Field(ge=0)
    handwritten_negative_records: int = Field(ge=0)
    exact_match_accuracy: float = Field(ge=0.0, le=1.0)
    macro_f1: float = Field(ge=0.0, le=1.0)
    micro_f1: float = Field(ge=0.0, le=1.0)
    ece: float = Field(ge=0.0, le=1.0)
    unresolved_rate: float = Field(ge=0.0, le=1.0)
    fallback_accuracy: float | None = Field(default=None, ge=0.0, le=1.0)
    handwritten_negative_rejection_rate: float | None = Field(
        default=None, ge=0.0, le=1.0
    )
    per_domain: dict[str, DomainMetrics]
    confusion_matrix: ConfusionMatrix
    latency: LatencyStats
    cost: CostStats
    threshold_sweep: list[ThresholdPoint] = Field(default_factory=list)
    recommended_threshold: float | None = Field(default=None, ge=0.0, le=1.0)


class StrategyComparisonReport(BaseModel):
    """Side-by-side comparison across evaluated routing strategies."""

    model_config = ConfigDict(extra="forbid")

    manifest_split: str = Field(min_length=1)
    generated_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
    reports: list[EvaluationReport] = Field(default_factory=list)
    best_macro_f1_strategy: StrategyName | None = None
    lowest_latency_p95_strategy: StrategyName | None = None
    lowest_cost_strategy: StrategyName | None = None
