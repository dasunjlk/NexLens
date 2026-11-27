"""Unit tests for ml.evaluation.metrics and ml.evaluation.thresholds."""

import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from evaluation.metrics import (
    compute_ece,
    compute_latency_stats,
    evaluate_predictions,
)
from evaluation.schemas import (
    PredictionRecord,
    PredictionSet,
    ScoredCandidate,
    StrategyName,
)
from evaluation.thresholds import apply_threshold, sweep_thresholds
from labelling.schema import (
    AnnotatorSubmission,
    DatasetManifest,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)


def _record(
    image_id: str,
    domains: list[DomainLabel],
    *,
    is_labelable: bool = True,
    is_general_fallback: bool = False,
    is_handwritten_negative: bool = False,
) -> DatasetRecord:
    return DatasetRecord(
        image_id=image_id,
        image_path=f"raw/{image_id}.jpg",
        image_source=ImageSourceType.TEAM_CAPTURE,
        source_detail="batch_1",
        licence="Team-Internal",
        consent_verified=True,
        annotator_1=AnnotatorSubmission(
            annotator_id="ann_1",
            domains=domains,
            is_labelable=is_labelable,
            is_general_fallback=is_general_fallback,
            is_handwritten_negative=is_handwritten_negative,
        ),
        ground_truth_domains=domains,
        is_labelable=is_labelable,
        is_general_fallback=is_general_fallback,
        is_handwritten_negative=is_handwritten_negative,
    )


def _pred(
    image_id: str,
    domain: DomainLabel | None,
    confidence: float,
    latency_ms: float,
    cost_usd: float = 0.0,
    *,
    unresolved: bool = False,
) -> PredictionRecord:
    candidates = (
        [ScoredCandidate(domain=domain, confidence=confidence)]
        if domain is not None
        else []
    )
    predicted = [] if (unresolved or domain is None) else [domain]
    return PredictionRecord(
        image_id=image_id,
        candidates=candidates,
        predicted_domains=predicted,
        unresolved=unresolved,
        latency_ms=latency_ms,
        cost_usd=cost_usd,
    )


def test_evaluate_predictions_perfect_and_slices() -> None:
    manifest = DatasetManifest(
        split="eval",
        records=[
            _record("img_1", [DomainLabel.TEXT]),
            _record("img_2", [DomainLabel.EQUATION]),
            _record("img_fb", [], is_general_fallback=True),
            _record("img_hw", [DomainLabel.TEXT], is_handwritten_negative=True),
            _record("img_bad", [], is_labelable=False),
        ],
    )
    pred_set = PredictionSet(
        strategy=StrategyName.VISION_CLASSIFIER,
        model_version="v0.1",
        predictions=[
            _pred("img_1", DomainLabel.TEXT, 1.0, 20.0, 0.001),
            _pred("img_2", DomainLabel.EQUATION, 1.0, 40.0, 0.001),
            _pred("img_fb", None, 0.0, 10.0, 0.0, unresolved=True),
            _pred("img_hw", None, 0.0, 15.0, 0.0, unresolved=True),
        ],
    )

    report = evaluate_predictions(manifest, pred_set)
    assert report.total_records == 5
    assert report.excluded_unlabelable == 1
    assert report.labelable_domain_records == 3
    assert report.general_fallback_records == 1
    assert report.handwritten_negative_records == 1
    assert report.fallback_accuracy == 1.0
    assert report.handwritten_negative_rejection_rate == 1.0
    assert report.per_domain[DomainLabel.EQUATION.value].f1 == 1.0
    assert report.ece == 0.0
    assert report.cost.total_usd == pytest.approx(0.002)


def test_evaluate_predictions_raises_on_missing_prediction() -> None:
    manifest = DatasetManifest(
        split="eval", records=[_record("img_1", [DomainLabel.TEXT])]
    )
    pred_set = PredictionSet(
        strategy=StrategyName.MANUAL_BASELINE,
        model_version="manual",
        predictions=[],
    )
    with pytest.raises(ValueError, match="Missing prediction"):
        evaluate_predictions(manifest, pred_set)


def test_latency_percentiles_and_ece() -> None:
    preds = [
        _pred("i1", DomainLabel.TEXT, 0.9, 10.0),
        _pred("i2", DomainLabel.TEXT, 0.8, 20.0),
        _pred("i3", DomainLabel.TEXT, 0.7, 30.0),
        _pred("i4", DomainLabel.TEXT, 0.6, 100.0),
    ]
    stats = compute_latency_stats(preds)
    assert stats.min_ms == 10.0
    assert stats.max_ms == 100.0
    assert stats.p50_ms == 25.0
    assert stats.p95_ms > 80.0

    manifest = DatasetManifest(
        split="eval",
        records=[
            _record("i1", [DomainLabel.TEXT]),
            _record("i2", [DomainLabel.EQUATION]),
        ],
    )
    pairs = [(manifest.records[0], preds[0]), (manifest.records[1], preds[1])]
    ece = compute_ece(pairs)
    assert 0.0 < ece <= 1.0


def test_threshold_sweep_and_apply_threshold() -> None:
    manifest = DatasetManifest(
        split="eval",
        records=[
            _record("i1", [DomainLabel.TEXT]),
            _record("i2", [DomainLabel.EQUATION]),
        ],
    )
    pred_set = PredictionSet(
        strategy=StrategyName.VISION_CLASSIFIER,
        model_version="v0.1",
        predictions=[
            _pred("i1", DomainLabel.TEXT, 0.9, 20.0),
            _pred("i2", DomainLabel.TEXT, 0.4, 25.0),
        ],
    )

    low_t = apply_threshold(pred_set.predictions[1], 0.5)
    assert low_t.unresolved is True
    assert low_t.predicted_domains == []

    points, recommended = sweep_thresholds(
        manifest,
        pred_set,
        thresholds=[0.3, 0.5, 0.95],
        manual_accuracy=0.9,
    )
    assert len(points) == 3
    assert points[0].coverage == 1.0
    assert points[0].auto_accuracy == 0.5
    assert points[1].coverage == 0.5
    assert points[1].auto_accuracy == 1.0
    assert points[2].coverage == 0.0
    assert recommended == 0.5
