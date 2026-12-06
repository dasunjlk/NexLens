"""Unit tests for ml.scripts.prepare_batch1."""

import csv
import json
import sys
from pathlib import Path

import pytest
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from scripts.prepare_batch1 import export_label_studio_tasks, prepare_images


def _create_test_image(path: Path, size: tuple[int, int] = (20, 10)) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img = Image.new("RGB", size, color=(120, 180, 90))
    exif = Image.Exif()
    exif[306] = "2026:12:06 10:00:00"
    exif[274] = 6  # Rotate 90 CW
    img.save(path, "JPEG", exif=exif.tobytes())


def test_prepare_images_strips_exif_and_transposes(tmp_path: Path) -> None:
    src = tmp_path / "collection"
    _create_test_image(src / "food" / "dish.jpg")
    _create_test_image(src / "text" / "page.png")

    dst = tmp_path / "raw" / "batch1"
    csv_path = tmp_path / "batch1_provenance.csv"

    count = prepare_images(src, dst_dir=dst, manifest_csv=csv_path, seed=42)
    assert count == 2

    out_files = sorted(dst.glob("*.jpg"))
    assert [p.name for p in out_files] == ["b1_0001.jpg", "b1_0002.jpg"]

    with Image.open(out_files[0]) as cleaned:
        assert dict(cleaned.getexif()) == {}
        assert cleaned.size == (10, 20)

    with csv_path.open("r", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    assert len(rows) == 2
    assert {r["original_folder"] for r in rows} == {"food", "text"}


def test_prepare_images_refuses_overwrite_without_force(tmp_path: Path) -> None:
    src = tmp_path / "collection"
    _create_test_image(src / "a.jpg")
    csv_path = tmp_path / "batch1_provenance.csv"
    dst = tmp_path / "raw" / "batch1"

    prepare_images(src, dst_dir=dst, manifest_csv=csv_path)
    with pytest.raises(FileExistsError):
        prepare_images(src, dst_dir=dst, manifest_csv=csv_path)


def test_export_label_studio_tasks_validates_and_writes_json(tmp_path: Path) -> None:
    csv_path = tmp_path / "batch1_provenance.csv"
    tasks_path = tmp_path / "batch1_tasks.json"
    with csv_path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(
            [
                "image_id",
                "image_path",
                "image_url",
                "original_folder",
                "original_filename",
                "date_taken",
                "image_source",
                "source_detail",
                "licence",
                "consent_verified",
            ]
        )
        writer.writerow(
            [
                "b1_0001",
                "ml/datasets/raw/batch1/b1_0001.jpg",
                "/data/local-files/?d=raw/batch1/b1_0001.jpg",
                "food",
                "dish.jpg",
                "",
                "public_dataset",
                "Food-101 evaluation / pizza/123.jpg",
                "MIT",
                "true",
            ]
        )

    count = export_label_studio_tasks(csv_path, tasks_path)
    assert count == 1
    payload = json.loads(tasks_path.read_text(encoding="utf-8"))
    assert payload[0]["data"]["image_id"] == "b1_0001"
    assert payload[0]["data"]["consent_verified"] is True
