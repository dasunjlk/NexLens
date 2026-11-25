"""Convert Label Studio JSON exports into canonical NexLens dataset manifests."""

import argparse
import json
from datetime import datetime
from pathlib import Path
from typing import Any, Literal

from labelling.schema import (
    AnnotatorSubmission,
    DatasetManifest,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)

NEEDS_ADJUDICATION_PREFIX = "NEEDS_ADJUDICATION"


def _extract_annotator_id(annotation: dict[str, Any], index: int) -> str:
    """Resolve a stable annotator identifier from a Label Studio annotation."""
    completed_by = annotation.get("completed_by")
    if isinstance(completed_by, dict):
        for key in ("email", "username", "id"):
            val = completed_by.get(key)
            if val is not None and str(val).strip():
                return str(val).strip()
    elif completed_by is not None and str(completed_by).strip():
        return str(completed_by).strip()
    return f"annotator_{index + 1}"


def _parse_timestamp(raw: Any) -> datetime | None:
    """Parse an ISO-8601 timestamp string if present."""
    if not isinstance(raw, str) or not raw.strip():
        return None
    normalized = raw.strip().replace("Z", "+00:00")
    return datetime.fromisoformat(normalized)


def _parse_submission(annotation: dict[str, Any], index: int) -> AnnotatorSubmission:
    """Convert a single Label Studio annotation dict into AnnotatorSubmission."""
    domains: list[DomainLabel] = []
    flags: set[str] = set()
    notes_parts: list[str] = []

    for item in annotation.get("result", []):
        from_name = item.get("from_name")
        value = item.get("value", {})
        if from_name == "domains":
            for choice in value.get("choices", []):
                domains.append(DomainLabel(choice))
        elif from_name == "flags":
            flags.update(str(choice) for choice in value.get("choices", []))
        elif from_name == "notes":
            for text in value.get("text", []):
                cleaned = str(text).strip()
                if cleaned:
                    notes_parts.append(cleaned)

    return AnnotatorSubmission(
        annotator_id=_extract_annotator_id(annotation, index),
        domains=domains,
        is_labelable="unlabelable_low_quality" not in flags,
        is_handwritten_negative="handwritten_negative" in flags,
        is_general_fallback="general_fallback" in flags,
        notes="\n".join(notes_parts) if notes_parts else None,
        annotated_at=_parse_timestamp(
            annotation.get("updated_at") or annotation.get("created_at")
        ),
    )


def _submissions_agree(a: AnnotatorSubmission, b: AnnotatorSubmission) -> bool:
    """Return True when two annotators agree on all domains and flags."""
    return (
        a.domains == b.domains
        and a.is_labelable == b.is_labelable
        and a.is_handwritten_negative == b.is_handwritten_negative
        and a.is_general_fallback == b.is_general_fallback
    )


def convert_task_to_record(task: dict[str, Any]) -> DatasetRecord:
    """Convert one Label Studio task entry into a validated DatasetRecord."""
    data = task.get("data", {})
    image_path = str(
        data.get("image_path") or data.get("image_url") or data.get("image") or ""
    ).strip()
    if not image_path:
        raise ValueError(f"Task {task.get('id')} is missing image_path/image_url")

    image_id = str(data.get("image_id") or task.get("id") or "").strip()
    if not image_id:
        raise ValueError("Task is missing both data.image_id and task.id")

    raw_source = str(data.get("image_source") or ImageSourceType.TEAM_CAPTURE.value)
    image_source = ImageSourceType(raw_source)
    source_detail = str(data.get("source_detail") or "label_studio_import").strip()
    licence = str(data.get("licence") or "Team-Internal").strip()
    consent_verified = bool(data.get("consent_verified", True))

    raw_annotations = [
        ann
        for ann in task.get("annotations", [])
        if not ann.get("was_cancelled", False)
    ]
    if not raw_annotations:
        raise ValueError(f"Task {image_id} has no active annotations")

    submissions: list[AnnotatorSubmission] = []
    seen_annotators: set[str] = set()
    for idx, ann in enumerate(raw_annotations):
        sub = _parse_submission(ann, idx)
        if sub.annotator_id in seen_annotators:
            continue
        seen_annotators.add(sub.annotator_id)
        submissions.append(sub)

    if len(submissions) > 2:
        raise ValueError(
            f"Task {image_id} has {len(submissions)} distinct annotators; expected at most 2"
        )

    annotator_1 = submissions[0]
    annotator_2 = submissions[1] if len(submissions) == 2 else None

    if annotator_2 is None or _submissions_agree(annotator_1, annotator_2):
        ground_truth_domains = list(annotator_1.domains)
        is_labelable = annotator_1.is_labelable
        is_handwritten_negative = annotator_1.is_handwritten_negative
        is_general_fallback = annotator_1.is_general_fallback
        adjudication_notes = None
    else:
        ground_truth_domains = []
        is_labelable = True
        is_handwritten_negative = False
        is_general_fallback = False
        adjudication_notes = (
            f"{NEEDS_ADJUDICATION_PREFIX}: "
            f"{annotator_1.annotator_id} vs {annotator_2.annotator_id}"
        )

    return DatasetRecord(
        image_id=image_id,
        image_path=image_path,
        image_source=image_source,
        source_detail=source_detail,
        licence=licence,
        consent_verified=consent_verified,
        annotator_1=annotator_1,
        annotator_2=annotator_2,
        ground_truth_domains=ground_truth_domains,
        is_labelable=is_labelable,
        is_handwritten_negative=is_handwritten_negative,
        is_general_fallback=is_general_fallback,
        adjudication_notes=adjudication_notes,
    )


def convert_label_studio_export(
    tasks: list[dict[str, Any]],
    split: Literal["train", "val", "eval"] = "eval",
) -> DatasetManifest:
    """Convert a list of Label Studio exported tasks into a DatasetManifest."""
    records = [convert_task_to_record(task) for task in tasks]
    return DatasetManifest(split=split, records=records)


def main(argv: list[str] | None = None) -> int:
    """CLI entry point to convert Label Studio JSON export to a manifest."""
    parser = argparse.ArgumentParser(
        description="Convert Label Studio JSON export to NexLens DatasetManifest JSON."
    )
    parser.add_argument(
        "--input", required=True, type=Path, help="Label Studio JSON file."
    )
    parser.add_argument(
        "--output", required=True, type=Path, help="Output manifest JSON file."
    )
    parser.add_argument(
        "--split",
        choices=("train", "val", "eval"),
        default="eval",
        help="Dataset split name (default: eval).",
    )
    args = parser.parse_args(argv)

    tasks = json.loads(args.input.read_text(encoding="utf-8"))
    manifest = convert_label_studio_export(tasks, split=args.split)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(manifest.model_dump_json(indent=2), encoding="utf-8")

    pending = [
        r.image_id
        for r in manifest.records
        if r.adjudication_notes
        and r.adjudication_notes.startswith(NEEDS_ADJUDICATION_PREFIX)
    ]
    print(
        f"Converted {len(manifest.records)} records to {args.output} "
        f"({len(pending)} needing adjudication)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
