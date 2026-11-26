"""Unit tests for ml.labelling.agreement."""

import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from labelling.agreement import compute_agreement, main
from labelling.schema import (
    AnnotatorSubmission,
    DatasetManifest,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)


def _paired_record(
    image_id: str,
    d1: list[DomainLabel],
    d2: list[DomainLabel],
) -> DatasetRecord:
    return DatasetRecord(
        image_id=image_id,
        image_path=f"raw/{image_id}.jpg",
        image_source=ImageSourceType.TEAM_CAPTURE,
        source_detail="batch_1",
        licence="Team-Internal",
        consent_verified=True,
        annotator_1=AnnotatorSubmission(annotator_id="ann_1", domains=d1),
        annotator_2=AnnotatorSubmission(annotator_id="ann_2", domains=d2),
        ground_truth_domains=d1 if d1 == d2 else [],
    )


def test_agreement_perfect_score() -> None:
    manifest = DatasetManifest(
        split="eval",
        records=[
            _paired_record("img_1", [DomainLabel.TEXT], [DomainLabel.TEXT]),
            _paired_record(
                "img_2", [DomainLabel.PREPARED_FOOD], [DomainLabel.PREPARED_FOOD]
            ),
            _paired_record("img_3", [DomainLabel.EQUATION], [DomainLabel.EQUATION]),
        ],
    )
    report = compute_agreement(manifest)

    assert report.paired_count == 3
    assert report.exact_match_rate == 1.0
    assert report.krippendorff_alpha == 1.0
    assert report.meets_threshold is True
    assert report.disagreement_image_ids == []
    assert report.per_domain_kappa[DomainLabel.TEXT.value] == 1.0


def test_agreement_detects_disagreements_and_threshold_failure() -> None:
    manifest = DatasetManifest(
        split="eval",
        records=[
            _paired_record("img_1", [DomainLabel.TEXT], [DomainLabel.PREPARED_FOOD]),
            _paired_record("img_2", [DomainLabel.PREPARED_FOOD], [DomainLabel.TEXT]),
        ],
    )
    report = compute_agreement(manifest, threshold=0.75)

    assert report.paired_count == 2
    assert report.exact_match_rate == 0.0
    assert report.krippendorff_alpha < 0.75
    assert report.meets_threshold is False
    assert report.disagreement_image_ids == ["img_1", "img_2"]


def test_agreement_requires_paired_records() -> None:
    manifest = DatasetManifest(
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
            )
        ],
    )
    with pytest.raises(ValueError, match="dual-annotated"):
        compute_agreement(manifest)


def test_agreement_cli_exit_codes(tmp_path: Path) -> None:
    manifest_path = tmp_path / "manifest.json"
    manifest = DatasetManifest(
        split="eval",
        records=[
            _paired_record("img_1", [DomainLabel.TEXT], [DomainLabel.TEXT]),
            _paired_record(
                "img_2", [DomainLabel.FLORA_FAUNA], [DomainLabel.FLORA_FAUNA]
            ),
        ],
    )
    manifest_path.write_text(manifest.model_dump_json(), encoding="utf-8")

    assert main(["--manifest", str(manifest_path), "--threshold", "0.75"]) == 0
