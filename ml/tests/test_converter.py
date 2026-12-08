"""Unit tests for ml.labelling.converter."""

import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from labelling.converter import (
    NEEDS_ADJUDICATION_PREFIX,
    convert_label_studio_export,
    convert_task_to_record,
    main,
)
from labelling.schema import DatasetManifest, DomainLabel, ImageSourceType


def _ls_annotation(
    annotator: str,
    domains: list[str],
    flags: list[str] | None = None,
    notes: str | None = None,
    *,
    was_cancelled: bool = False,
) -> dict[str, object]:
    result: list[dict[str, object]] = [
        {"from_name": "domains", "value": {"choices": domains}},
    ]
    if flags:
        result.append({"from_name": "flags", "value": {"choices": flags}})
    if notes:
        result.append({"from_name": "notes", "value": {"text": [notes]}})
    return {
        "completed_by": {"email": annotator},
        "created_at": "2026-11-25T10:00:00Z",
        "was_cancelled": was_cancelled,
        "result": result,
    }


def _ls_task(
    task_id: int = 1,
    image_id: str = "img_001",
    annotations: list[dict[str, object]] | None = None,
) -> dict[str, object]:
    return {
        "id": task_id,
        "data": {
            "image_id": image_id,
            "image_url": f"/data/local-files/?d=raw/{image_id}.jpg",
            "image_source": "team_capture",
            "source_detail": "batch_1",
            "licence": "Team-Internal",
            "consent_verified": True,
        },
        "annotations": annotations or [],
    }


def test_convert_agreed_dual_annotations() -> None:
    task = _ls_task(
        annotations=[
            _ls_annotation("a1@nexlens.dev", ["text", "packaged_product"]),
            _ls_annotation("a2@nexlens.dev", ["packaged_product", "text"]),
        ]
    )
    record = convert_task_to_record(task)

    assert record.image_id == "img_001"
    assert record.image_source == ImageSourceType.TEAM_CAPTURE
    assert record.ground_truth_domains == [
        DomainLabel.PACKAGED_PRODUCT,
        DomainLabel.TEXT,
    ]
    assert record.adjudication_notes is None


def test_convert_disagreed_annotations_flags_adjudication() -> None:
    task = _ls_task(
        annotations=[
            _ls_annotation("a1@nexlens.dev", ["text"]),
            _ls_annotation("a2@nexlens.dev", ["text", "prepared_food"], notes="Menu"),
        ]
    )
    record = convert_task_to_record(task)

    assert record.ground_truth_domains == []
    assert record.adjudication_notes is not None
    assert record.adjudication_notes.startswith(NEEDS_ADJUDICATION_PREFIX)
    assert record.annotator_2 is not None
    assert record.annotator_2.notes == "Menu"


def test_convert_skips_cancelled_and_handles_flags() -> None:
    task = _ls_task(
        annotations=[
            _ls_annotation("a1@nexlens.dev", ["text"], was_cancelled=True),
            _ls_annotation(
                "a1@nexlens.dev",
                [],
                flags=["general_fallback"],
            ),
        ]
    )
    record = convert_task_to_record(task)

    assert record.is_general_fallback is True
    assert record.ground_truth_domains == []


def test_convert_rejects_missing_annotations_or_image() -> None:
    with pytest.raises(ValueError, match="no active annotations"):
        convert_task_to_record(_ls_task(annotations=[]))

    with pytest.raises(ValueError, match="missing image_path"):
        convert_task_to_record({"id": 1, "data": {}, "annotations": []})


def test_convert_rejects_more_than_two_annotators() -> None:
    task = _ls_task(
        annotations=[
            _ls_annotation("a1", ["text"]),
            _ls_annotation("a2", ["text"]),
            _ls_annotation("a3", ["text"]),
        ]
    )
    with pytest.raises(ValueError, match="at most 2"):
        convert_task_to_record(task)


def test_converter_cli_writes_manifest(tmp_path: Path) -> None:
    export_path = tmp_path / "export.json"
    out_path = tmp_path / "manifest.json"
    export_path.write_text(
        json.dumps(
            [
                _ls_task(
                    1,
                    "img_001",
                    annotations=[_ls_annotation("a1", ["equation"])],
                )
            ]
        ),
        encoding="utf-8",
    )

    exit_code = main(
        ["--input", str(export_path), "--output", str(out_path), "--split", "eval"]
    )
    assert exit_code == 0

    manifest = DatasetManifest.model_validate_json(out_path.read_text(encoding="utf-8"))
    assert len(manifest.records) == 1
    assert manifest.records[0].ground_truth_domains == [DomainLabel.EQUATION]
    assert convert_label_studio_export([], split="val").records == []
