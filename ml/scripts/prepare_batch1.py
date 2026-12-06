"""Prepare Batch 1 evaluation images and Label Studio task JSON (T010)."""

from __future__ import annotations

import argparse
import csv
import json
import random
from pathlib import Path

from PIL import Image, ImageOps

SUPPORTED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}
VALID_IMAGE_SOURCES = {"team_capture", "public_dataset", "consented_user"}
DEFAULT_DST_DIR = Path("ml/datasets/raw/batch1")
DEFAULT_MANIFEST_CSV = Path("ml/datasets/batch1_provenance.csv")
DEFAULT_TASKS_JSON = Path("ml/datasets/batch1_tasks.json")
CSV_COLUMNS = [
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


def _extract_date_taken(img: Image.Image) -> str:
    """Extract original capture timestamp from EXIF before stripping metadata."""
    exif = img.getexif()
    if not exif:
        return ""
    exif_ifd = exif.get_ifd(0x8769)
    date_val = exif_ifd.get(36867) or exif.get(306) or ""
    return str(date_val).strip()


def _parse_bool(raw: str) -> bool:
    """Parse a CSV boolean value strictly."""
    normalized = raw.strip().lower()
    if normalized in {"true", "1", "yes", "y"}:
        return True
    if normalized in {"false", "0", "no", "n"}:
        return False
    raise ValueError(f"Invalid boolean value for consent_verified: {raw!r}")


def prepare_images(
    src_dir: Path,
    dst_dir: Path = DEFAULT_DST_DIR,
    manifest_csv: Path = DEFAULT_MANIFEST_CSV,
    *,
    seed: int = 42,
    prefix: str = "b1",
    quality: int = 95,
    force: bool = False,
) -> int:
    """Strip EXIF/GPS, fix orientation, shuffle, rename, and write provenance CSV."""
    if not src_dir.is_dir():
        raise FileNotFoundError(f"Source folder does not exist: {src_dir}")
    if manifest_csv.exists() and not force:
        raise FileExistsError(
            f"{manifest_csv} already exists; pass --force to overwrite"
        )

    files = sorted(
        (
            p
            for p in src_dir.rglob("*")
            if p.is_file() and p.suffix.lower() in SUPPORTED_EXTENSIONS
        ),
        key=lambda p: p.relative_to(src_dir).as_posix(),
    )
    if not files:
        raise ValueError(f"No supported images found under {src_dir}")

    random.Random(seed).shuffle(files)
    dst_dir.mkdir(parents=True, exist_ok=True)
    manifest_csv.parent.mkdir(parents=True, exist_ok=True)

    rows: list[dict[str, str]] = []
    for index, src_path in enumerate(files, start=1):
        image_id = f"{prefix}_{index:04d}"
        out_path = dst_dir / f"{image_id}.jpg"
        with Image.open(src_path) as img:
            date_taken = _extract_date_taken(img)
            cleaned = ImageOps.exif_transpose(img).convert("RGB")
            cleaned.save(out_path, "JPEG", quality=quality)

        rel_to_datasets = f"raw/{dst_dir.name}/{out_path.name}"
        rows.append(
            {
                "image_id": image_id,
                "image_path": out_path.as_posix(),
                "image_url": f"/data/local-files/?d={rel_to_datasets}",
                "original_folder": src_path.parent.name,
                "original_filename": src_path.name,
                "date_taken": date_taken,
                "image_source": "",
                "source_detail": "",
                "licence": "",
                "consent_verified": "",
            }
        )

    with manifest_csv.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=CSV_COLUMNS)
        writer.writeheader()
        writer.writerows(rows)

    return len(rows)


def export_label_studio_tasks(
    manifest_csv: Path = DEFAULT_MANIFEST_CSV,
    tasks_json: Path = DEFAULT_TASKS_JSON,
) -> int:
    """Validate provenance CSV and write Label Studio import tasks JSON."""
    if not manifest_csv.is_file():
        raise FileNotFoundError(f"Provenance CSV not found: {manifest_csv}")

    tasks: list[dict[str, dict[str, object]]] = []
    with manifest_csv.open("r", newline="", encoding="utf-8") as handle:
        reader = csv.DictReader(handle)
        for row_num, row in enumerate(reader, start=2):
            image_id = (row.get("image_id") or "").strip()
            image_source = (row.get("image_source") or "").strip()
            source_detail = (row.get("source_detail") or "").strip()
            licence = (row.get("licence") or "").strip()
            consent_raw = (row.get("consent_verified") or "").strip()

            if image_source not in VALID_IMAGE_SOURCES:
                raise ValueError(
                    f"Row {row_num} ({image_id}): image_source must be one of "
                    f"{sorted(VALID_IMAGE_SOURCES)}, got {image_source!r}"
                )
            if not source_detail:
                raise ValueError(
                    f"Row {row_num} ({image_id}): source_detail must not be empty"
                )
            if not licence:
                raise ValueError(
                    f"Row {row_num} ({image_id}): licence must not be empty"
                )

            tasks.append(
                {
                    "data": {
                        "image_id": image_id,
                        "image_path": (row.get("image_path") or "").strip(),
                        "image_url": (row.get("image_url") or "").strip(),
                        "image_source": image_source,
                        "source_detail": source_detail,
                        "licence": licence,
                        "consent_verified": _parse_bool(consent_raw),
                    }
                }
            )

    tasks_json.parent.mkdir(parents=True, exist_ok=True)
    tasks_json.write_text(json.dumps(tasks, indent=2), encoding="utf-8")
    return len(tasks)


def main() -> None:
    """CLI entrypoint for Batch 1 preparation and Label Studio task export."""
    parser = argparse.ArgumentParser(
        description="Prepare Batch 1 images and Label Studio tasks."
    )
    parser.add_argument(
        "src_dir",
        nargs="?",
        type=Path,
        help="Folder containing collected Batch 1 images (subfolders supported).",
    )
    parser.add_argument("--dst-dir", type=Path, default=DEFAULT_DST_DIR)
    parser.add_argument("--manifest-csv", type=Path, default=DEFAULT_MANIFEST_CSV)
    parser.add_argument("--tasks-json", type=Path, default=DEFAULT_TASKS_JSON)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument(
        "--force",
        action="store_true",
        help="Overwrite existing provenance CSV when preparing images.",
    )
    parser.add_argument(
        "--export-tasks",
        action="store_true",
        help="Validate provenance CSV and write Label Studio import JSON.",
    )
    args = parser.parse_args()

    if args.export_tasks:
        count = export_label_studio_tasks(args.manifest_csv, args.tasks_json)
        print(f"Exported {count} Label Studio tasks to {args.tasks_json}")
        return

    if args.src_dir is None:
        parser.error("src_dir is required unless --export-tasks is specified")

    count = prepare_images(
        args.src_dir,
        dst_dir=args.dst_dir,
        manifest_csv=args.manifest_csv,
        seed=args.seed,
        force=args.force,
    )
    print(f"Processed {count} images into {args.dst_dir}")
    print(f"Fill provenance columns in {args.manifest_csv}, then run --export-tasks.")


if __name__ == "__main__":
    main()
