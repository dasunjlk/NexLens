import csv
from pathlib import Path

ROOT = Path("ml/datasets")
IMAGE_DIR = ROOT / "raw" / "batch2"
MANIFEST = ROOT / "labels" / "batch2" / "batch2_manifest.csv"

EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}

HEADER = [
    "image_id",
    "original_filename",
    "source",
    "capturer",
    "date_taken",
    "licence_consent",
    "domain",
]

MANIFEST.parent.mkdir(parents=True, exist_ok=True)

rows = []

for image in sorted(IMAGE_DIR.iterdir()):
    if image.suffix.lower() not in EXTENSIONS:
        continue

    rows.append(
        [
            image.stem,  # image_id
            image.name,  # original_filename
            "Google Images search; original source unknown",  # source
            "Unknown",  # capturer
            "Unknown",  # date_taken
            "Unknown (licence and consent not verified)",  # licence_consent
            "Unknown",  # domain
        ]
    )

with open(MANIFEST, "w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f, lineterminator="\n")
    writer.writerow(HEADER)
    writer.writerows(rows)

print(f"Created {len(rows)} rows")
print(MANIFEST)
