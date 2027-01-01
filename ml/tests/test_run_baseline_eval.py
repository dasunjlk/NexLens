"""Unit tests for ml.scripts.run_baseline_eval (T036)."""

import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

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
from scripts.run_baseline_eval import load_api_key_from_env, main, run_baseline


def _manifest_fixture() -> DatasetManifest:
    return DatasetManifest(
        split="eval",
        records=[
            DatasetRecord(
                image_id="b1_0001",
                image_path="raw/b1_0001.jpg",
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
                image_id="b1_0002",
                image_path="raw/b1_0002.jpg",
                image_source=ImageSourceType.TEAM_CAPTURE,
                source_detail="batch_1",
                licence="Team-Internal",
                consent_verified=True,
                annotator_1=AnnotatorSubmission(
                    annotator_id="ann_1", domains=[DomainLabel.PACKAGED_PRODUCT]
                ),
                ground_truth_domains=[DomainLabel.PACKAGED_PRODUCT],
            ),
        ],
    )


def test_load_api_key_from_env_file(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    env_file = tmp_path / ".env"
    env_file.write_text(
        '# comment\nOTHER=1\nGEMINI_API_KEY="test-secret-key"\n',
        encoding="utf-8",
    )
    assert load_api_key_from_env(env_file) == "test-secret-key"


def test_run_baseline_end_to_end_with_signals_and_fixtures(tmp_path: Path) -> None:
    manifest_path = tmp_path / "eval_manifest.json"
    manifest_path.write_text(_manifest_fixture().model_dump_json(), encoding="utf-8")

    vision_preds = PredictionSet(
        strategy=StrategyName.VISION_CLASSIFIER,
        model_version="vlm-gemini-v1",
        predictions=[
            PredictionRecord(
                image_id="b1_0001",
                candidates=[ScoredCandidate(domain=DomainLabel.TEXT, confidence=0.92)],
                predicted_domains=[DomainLabel.TEXT],
                latency_ms=110.0,
                cost_usd=0.0001,
            ),
            PredictionRecord(
                image_id="b1_0002",
                candidates=[
                    ScoredCandidate(
                        domain=DomainLabel.PACKAGED_PRODUCT, confidence=0.88
                    )
                ],
                predicted_domains=[DomainLabel.PACKAGED_PRODUCT],
                latency_ms=120.0,
                cost_usd=0.0001,
            ),
        ],
    )
    vision_path = tmp_path / "vision.json"
    vision_path.write_text(vision_preds.model_dump_json(), encoding="utf-8")

    signals_path = tmp_path / "signals.json"
    signals_path.write_text(
        json.dumps(
            {
                "b1_0001": {
                    "barcodes": [],
                    "ocr": {
                        "text": "Printed book page text",
                        "blocks": ["Printed book page text"],
                    },
                },
                "b1_0002": {
                    "barcodes": [{"format": "ean13", "is_valid": True}],
                    "ocr": {"text": "", "blocks": []},
                },
            }
        ),
        encoding="utf-8",
    )

    preds_dir = tmp_path / "saved_preds"
    out_json = tmp_path / "report.json"
    out_md = tmp_path / "report.md"

    code = main(
        [
            "--manifest",
            str(manifest_path),
            "--vision-predictions",
            str(vision_path),
            "--prefilter-signals",
            str(signals_path),
            "--include-manual-baseline",
            "--save-predictions-dir",
            str(preds_dir),
            "--output",
            str(out_json),
            "--markdown",
            str(out_md),
        ]
    )
    assert code == 0

    report = StrategyComparisonReport.model_validate_json(
        out_json.read_text(encoding="utf-8")
    )
    assert len(report.reports) == 3
    assert (preds_dir / "vision_classifier.json").is_file()
    assert (preds_dir / "deterministic_prefilter.json").is_file()
    assert (preds_dir / "manual_baseline.json").is_file()
    assert out_md.is_file()


def test_run_baseline_requires_at_least_one_strategy(tmp_path: Path) -> None:
    manifest_path = tmp_path / "eval_manifest.json"
    manifest_path.write_text(_manifest_fixture().model_dump_json(), encoding="utf-8")
    with pytest.raises(ValueError, match="No strategy inputs"):
        run_baseline(
            manifest_path=manifest_path,
            repo_root=tmp_path,
            output_path=tmp_path / "out.json",
            markdown_path=None,
        )
