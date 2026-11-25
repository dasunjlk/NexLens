"""Unit tests for ml.labelling.schema."""

import sys
from pathlib import Path

import pytest
from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from labelling.schema import (
    AnnotatorSubmission,
    DatasetManifest,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)


def _make_submission(
    annotator_id: str = "ann_1",
    domains: list[DomainLabel] | None = None,
    *,
    is_labelable: bool = True,
    is_handwritten_negative: bool = False,
    is_general_fallback: bool = False,
) -> AnnotatorSubmission:
    return AnnotatorSubmission(
        annotator_id=annotator_id,
        domains=domains if domains is not None else [DomainLabel.TEXT],
        is_labelable=is_labelable,
        is_handwritten_negative=is_handwritten_negative,
        is_general_fallback=is_general_fallback,
    )


def _make_record(
    image_id: str = "img_001",
    annotator_1: AnnotatorSubmission | None = None,
    annotator_2: AnnotatorSubmission | None = None,
    ground_truth_domains: list[DomainLabel] | None = None,
) -> DatasetRecord:
    return DatasetRecord(
        image_id=image_id,
        image_path=f"raw/{image_id}.jpg",
        image_source=ImageSourceType.TEAM_CAPTURE,
        source_detail="sprint1_batch1",
        licence="Team-Internal",
        consent_verified=True,
        annotator_1=annotator_1 or _make_submission("ann_1"),
        annotator_2=annotator_2,
        ground_truth_domains=(
            ground_truth_domains
            if ground_truth_domains is not None
            else [DomainLabel.TEXT]
        ),
    )


def test_domain_labels_match_backend_recognition_domains() -> None:
    expected = {
        "text",
        "packaged_product",
        "prepared_food",
        "flora_fauna",
        "equation",
    }
    assert {domain.value for domain in DomainLabel} == expected


def test_submission_deduplicates_and_sorts_domains() -> None:
    sub = _make_submission(
        domains=[
            DomainLabel.TEXT,
            DomainLabel.EQUATION,
            DomainLabel.TEXT,
        ]
    )
    assert sub.domains == [DomainLabel.EQUATION, DomainLabel.TEXT]


def test_submission_rejects_domains_when_unlabelable() -> None:
    with pytest.raises(ValidationError, match="unlabelable"):
        _make_submission(domains=[DomainLabel.TEXT], is_labelable=False)


def test_submission_rejects_domains_when_general_fallback() -> None:
    with pytest.raises(ValidationError, match="general fallback"):
        _make_submission(domains=[DomainLabel.TEXT], is_general_fallback=True)


def test_submission_rejects_unlabelable_and_general_fallback_together() -> None:
    with pytest.raises(ValidationError, match="cannot also be marked general fallback"):
        _make_submission(
            domains=[],
            is_labelable=False,
            is_general_fallback=True,
        )


def test_record_rejects_same_annotator_twice() -> None:
    with pytest.raises(ValidationError, match="distinct annotator_id"):
        _make_record(
            annotator_1=_make_submission("ann_1"),
            annotator_2=_make_submission("ann_1"),
        )


def test_manifest_rejects_duplicate_image_ids() -> None:
    with pytest.raises(ValidationError, match="Duplicate image_id"):
        DatasetManifest(
            split="eval",
            records=[_make_record("img_001"), _make_record("img_001")],
        )


def test_manifest_json_round_trip() -> None:
    manifest = DatasetManifest(
        split="eval",
        records=[
            _make_record(
                "img_001",
                annotator_1=_make_submission(
                    "ann_1", [DomainLabel.TEXT, DomainLabel.EQUATION]
                ),
                annotator_2=_make_submission(
                    "ann_2", [DomainLabel.EQUATION, DomainLabel.TEXT]
                ),
                ground_truth_domains=[DomainLabel.EQUATION, DomainLabel.TEXT],
            )
        ],
    )
    restored = DatasetManifest.model_validate_json(manifest.model_dump_json())
    assert restored == manifest
