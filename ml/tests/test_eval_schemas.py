"""Unit tests for ml.evaluation.schemas and ml.evaluation.strategy."""

import sys
from pathlib import Path

import pytest
from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from evaluation.schemas import (
    ConfusionMatrix,
    PredictionRecord,
    PredictionSet,
    ScoredCandidate,
    StrategyName,
)
from evaluation.strategy import FixtureStrategy
from labelling.schema import (
    AnnotatorSubmission,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)


def _sample_record(image_id: str = "img_1") -> DatasetRecord:
    return DatasetRecord(
        image_id=image_id,
        image_path=f"raw/{image_id}.jpg",
        image_source=ImageSourceType.TEAM_CAPTURE,
        source_detail="batch_1",
        licence="Team-Internal",
        consent_verified=True,
        annotator_1=AnnotatorSubmission(
            annotator_id="ann_1", domains=[DomainLabel.TEXT]
        ),
        ground_truth_domains=[DomainLabel.TEXT],
    )


def test_prediction_record_sorts_candidates_and_deduplicates_domains() -> None:
    pred = PredictionRecord(
        image_id="img_1",
        candidates=[
            ScoredCandidate(domain=DomainLabel.EQUATION, confidence=0.4),
            ScoredCandidate(domain=DomainLabel.TEXT, confidence=0.9),
        ],
        predicted_domains=[DomainLabel.TEXT, DomainLabel.EQUATION, DomainLabel.TEXT],
        latency_ms=42.5,
        cost_usd=0.001,
    )
    assert pred.candidates[0].domain == DomainLabel.TEXT
    assert pred.predicted_domains == [DomainLabel.EQUATION, DomainLabel.TEXT]


def test_prediction_record_rejects_unresolved_with_domains() -> None:
    with pytest.raises(ValidationError, match="unresolved"):
        PredictionRecord(
            image_id="img_1",
            predicted_domains=[DomainLabel.TEXT],
            unresolved=True,
            latency_ms=10.0,
        )


def test_prediction_set_rejects_duplicate_image_ids() -> None:
    with pytest.raises(ValidationError, match="Duplicate image_id"):
        PredictionSet(
            strategy=StrategyName.VISION_CLASSIFIER,
            model_version="v0.1",
            predictions=[
                PredictionRecord(image_id="img_1", latency_ms=10.0),
                PredictionRecord(image_id="img_1", latency_ms=12.0),
            ],
        )


def test_confusion_matrix_validates_square_dimensions() -> None:
    with pytest.raises(ValidationError, match="2x2"):
        ConfusionMatrix(labels=["text", "unresolved"], matrix=[[1, 0]])


def test_fixture_strategy_loads_file_and_predicts(tmp_path: Path) -> None:
    pred_set = PredictionSet(
        strategy=StrategyName.DETERMINISTIC_PREFILTER,
        model_version="prefilter-v1",
        predictions=[
            PredictionRecord(
                image_id="img_1",
                candidates=[ScoredCandidate(domain=DomainLabel.TEXT, confidence=0.95)],
                predicted_domains=[DomainLabel.TEXT],
                latency_ms=15.0,
            )
        ],
    )
    fixture_path = tmp_path / "preds.json"
    fixture_path.write_text(pred_set.model_dump_json(), encoding="utf-8")

    strategy = FixtureStrategy.from_json_file(fixture_path)
    batch = strategy.predict_batch([_sample_record("img_1")])
    assert batch.strategy == StrategyName.DETERMINISTIC_PREFILTER
    assert batch.predictions[0].predicted_domains == [DomainLabel.TEXT]

    with pytest.raises(KeyError, match="img_missing"):
        strategy.predict(_sample_record("img_missing"))
