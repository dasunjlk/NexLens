"""Unit tests for ml.evaluation.comparator and ml.evaluation.runner."""

import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from evaluation.comparator import format_markdown_report
from evaluation.runner import main, run_evaluation
from evaluation.schemas import (
    PredictionRecord,
    PredictionSet,
    ScoredCandidate,
    StrategyComparisonReport,
    StrategyName,
)
from labelling.schema import (
    AnnotatorSubmission,
    DatasetManifest,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)


def _manifest_fixture() -> DatasetManifest:
    return DatasetManifest(
        split="eval",
        records=[
            DatasetRecord(
                image_id="img_1",
                image_path="raw/img_1.jpg",
                image_source=ImageSourceType.TEAM_CAPTURE,
                source_detail="batch_1",
                licence="Team-Internal",
                consent_verified=True,
                annotator_1=AnnotatorSubmission(
                    annotator_id="ann_1", domains=[DomainLabel.TEXT]
                ),
                ground_truth_domains=[DomainLabel.TEXT],
            ),
            DatasetRecord(
                image_id="img_2",
                image_path="raw/img_2.jpg",
                image_source=ImageSourceType.TEAM_CAPTURE,
                source_detail="batch_1",
                licence="Team-Internal",
                consent_verified=True,
                annotator_1=AnnotatorSubmission(
                    annotator_id="ann_1", domains=[DomainLabel.PREPARED_FOOD]
                ),
                ground_truth_domains=[DomainLabel.PREPARED_FOOD],
            ),
        ],
    )


def _pred_set(
    strategy: StrategyName,
    version: str,
    d1_ok: bool,
    latency: float,
    cost: float,
) -> PredictionSet:
    return PredictionSet(
        strategy=strategy,
        model_version=version,
        predictions=[
            PredictionRecord(
                image_id="img_1",
                candidates=[
                    ScoredCandidate(
                        domain=DomainLabel.TEXT if d1_ok else DomainLabel.EQUATION,
                        confidence=0.9,
                    )
                ],
                predicted_domains=[DomainLabel.TEXT if d1_ok else DomainLabel.EQUATION],
                latency_ms=latency,
                cost_usd=cost,
            ),
            PredictionRecord(
                image_id="img_2",
                candidates=[
                    ScoredCandidate(domain=DomainLabel.PREPARED_FOOD, confidence=0.85)
                ],
                predicted_domains=[DomainLabel.PREPARED_FOOD],
                latency_ms=latency + 5.0,
                cost_usd=cost,
            ),
        ],
    )


def test_run_evaluation_and_markdown_formatting() -> None:
    manifest = _manifest_fixture()
    vision = _pred_set(StrategyName.VISION_CLASSIFIER, "v1", True, 30.0, 0.0)
    prefilter = _pred_set(
        StrategyName.DETERMINISTIC_PREFILTER, "pf1", False, 15.0, 0.001
    )
    manual = _pred_set(StrategyName.MANUAL_BASELINE, "manual", True, 1200.0, 0.0)

    comparison = run_evaluation(manifest, [vision, prefilter, manual])
    assert comparison.best_macro_f1_strategy == StrategyName.VISION_CLASSIFIER
    assert (
        comparison.lowest_latency_p95_strategy == StrategyName.DETERMINISTIC_PREFILTER
    )
    assert comparison.lowest_cost_strategy == StrategyName.VISION_CLASSIFIER

    md = format_markdown_report(comparison)
    assert "# Evaluation Report — `eval` split" in md
    assert "### Confusion Matrix" in md
    assert "### Threshold Sweep" in md


def test_run_evaluation_requires_at_least_one_prediction_set() -> None:
    with pytest.raises(ValueError, match="At least one PredictionSet"):
        run_evaluation(_manifest_fixture(), [])


def test_runner_cli_writes_json_and_markdown(tmp_path: Path) -> None:
    manifest_path = tmp_path / "manifest.json"
    vision_path = tmp_path / "vision.json"
    out_json = tmp_path / "report.json"
    out_md = tmp_path / "report.md"

    manifest_path.write_text(_manifest_fixture().model_dump_json(), encoding="utf-8")
    vision_path.write_text(
        _pred_set(
            StrategyName.VISION_CLASSIFIER, "v1", True, 25.0, 0.0
        ).model_dump_json(),
        encoding="utf-8",
    )

    exit_code = main(
        [
            "--manifest",
            str(manifest_path),
            "--predictions",
            str(vision_path),
            "--output",
            str(out_json),
            "--markdown",
            str(out_md),
            "--thresholds",
            "0.5",
            "0.8",
        ]
    )
    assert exit_code == 0

    parsed = StrategyComparisonReport.model_validate_json(
        out_json.read_text(encoding="utf-8")
    )
    assert len(parsed.reports) == 1
    assert out_md.exists()
