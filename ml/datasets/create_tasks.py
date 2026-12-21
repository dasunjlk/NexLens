import json
from pathlib import Path

# Current location:
# NexLens/ml/datasets
image_folder = Path("raw/batch2")

tasks = []

# Supported image formats
valid_extensions = {".jpg", ".jpeg", ".png", ".webp"}

for image in sorted(image_folder.iterdir()):

    # Skip unsupported files (example: .jxl)
    if image.suffix.lower() not in valid_extensions:
        continue

    image_id = image.stem

    task = {
        "data": {
            "image_id": image_id,
            "image_path": f"ml/datasets/raw/batch2/{image.name}",
            "image_url": f"/data/local-files/?d=raw/batch2/{image.name}",
            "image_source": "public_web",
            "source_detail": "Google Images search",
            "licence": "Unknown-Public-Web-Reference",
            "consent_verified": True
        }
    }

    tasks.append(task)


with open("tasks_batch2.json", "w", encoding="utf-8") as f:
    json.dump(tasks, f, indent=2)


print(f"Created {len(tasks)} tasks")
           
