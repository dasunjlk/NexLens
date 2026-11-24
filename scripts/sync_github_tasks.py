#!/usr/bin/env python3
"""Sync task board from GitHub Issues & Milestones to docs/task.md and docs/task.html.

Fetches open and closed issues and milestones from the repository, maps them
to NexLens task board rows, and updates docs/task.md and docs/task.html.
"""

from __future__ import annotations

import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

REPO_DEFAULT = "dasunjlk/NexLens"
ASSIGNEE_MAP = {
    "dasunjlk": "Dasun",
    "isirabhanuka": "Isira",
    "pawanikaushi": "Pawani",
    "sivavarmi": "Varminsiva",
}
AREA_MAP = {
    "repository-wide": "Repository-wide",
    "ci-and-infrastructure": "CI and infrastructure",
    "product-data": "Product data",
    "platform-services": "Platform services",
    "api-contracts": "API contracts",
    "mobile-app-shell": "Mobile app shell",
    "dataset-and-labelling": "Dataset and labelling",
    "evaluation": "Evaluation",
    "mobile-local-data": "Mobile local data",
    "backend-database": "Backend database",
    "backend-api": "Backend API",
    "text-pipeline": "Text pipeline",
    "mobile-shared-ui": "Mobile shared UI",
    "mobile-capture": "Mobile capture",
    "mobile-ui": "Mobile UI",
    "router": "Router",
    "testing": "Testing",
    "equation-pipeline": "Equation pipeline",
    "mobile-app-flow": "Mobile app flow",
    "ai-models": "AI models",
    "food-pipeline": "Food pipeline",
    "flora-and-fauna-pipeline": "Flora and fauna pipeline",
    "privacy-and-security": "Privacy and security",
    "conversation": "Conversation",
    "video-pipeline": "Video pipeline",
}


def fetch_json(url: str, token: str | None = None) -> list | dict:
    """Fetch JSON from GitHub API."""
    headers = {
        "User-Agent": "NexLens-Task-Sync",
        "Accept": "application/vnd.github+json",
    }
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read().decode("utf-8"))


def get_all_issues(repo: str, token: str | None = None) -> list[dict]:
    """Fetch all open and closed issues handling pagination."""
    issues = []
    page = 1
    while True:
        url = f"https://api.github.com/repos/{repo}/issues?state=all&per_page=100&page={page}"
        data = fetch_json(url, token)
        if not isinstance(data, list) or not data:
            break
        issues.extend(data)
        if len(data) < 100:
            break
        page += 1
    return issues


def parse_existing_task_md(path: Path) -> dict[str, dict[str, str]]:
    """Parse existing task.md to preserve metadata defaults."""
    tasks = {}
    if not path.is_file():
        return tasks
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.split("|")[1:-1]]
        if len(cells) >= 9 and re.match(r"^T\d+$", cells[0]):
            tasks[cells[0]] = {
                "id": cells[0],
                "sprint": cells[1],
                "title": cells[2],
                "status": cells[3],
                "owner": cells[4],
                "days": cells[5],
                "deps": cells[6],
                "branch": cells[7].replace("`", ""),
                "area": cells[8],
            }
    return tasks


def determine_status(issue: dict, existing_status: str | None) -> str:
    """Determine board status from GitHub issue state and labels."""
    if issue.get("state") == "closed":
        return "Done"

    labels = [l.get("name", "").lower() for l in issue.get("labels", [])]
    for lbl in labels:
        if "in-progress" in lbl or "in progress" in lbl:
            return "InProgress"
        if "review" in lbl:
            return "Review"
        if "ready" in lbl:
            return "Ready"
        if "blocked" in lbl:
            return "Blocked"

    # Default to existing status or Blocked
    return existing_status or "Blocked"


def extract_owner(issue: dict, existing_owner: str | None) -> str:
    """Extract owner from label, body or assignee."""
    labels = [l.get("name", "") for l in issue.get("labels", [])]
    for lbl in labels:
        if lbl.lower().startswith("owner:"):
            name = lbl.split(":", 1)[1].strip()
            if name.lower() == "varmina":
                return "Varminsiva"
            return name

    body = issue.get("body") or ""
    m = re.search(r"\*\*Owner:\*\*\s*([A-Za-z]+)", body)
    if m:
        name = m.group(1).strip()
        if name.lower() == "varmina":
            return "Varminsiva"
        return name

    assignees = issue.get("assignees", [])
    if assignees:
        login = assignees[0].get("login", "")
        return ASSIGNEE_MAP.get(login.lower(), login)

    return existing_owner or "TBD"


def extract_area(issue: dict, existing_area: str | None) -> str:
    """Extract area from labels or body."""
    labels = [l.get("name", "") for l in issue.get("labels", [])]
    for lbl in labels:
        if lbl.lower().startswith("area:"):
            raw = lbl.split(":", 1)[1].strip().lower()
            return AREA_MAP.get(raw, raw.replace("-", " ").capitalize())

    return existing_area or "General"


def extract_metadata_from_body(
    body: str, existing: dict[str, str] | None
) -> dict[str, str]:
    """Extract estimate, dependencies, and branch from issue body if present."""
    result = {
        "days": (existing.get("days") if existing else None) or "1",
        "deps": (existing.get("deps") if existing else None) or "None",
        "branch": (existing.get("branch") if existing else None) or "",
    }
    if not body:
        return result

    m_est = re.search(r"\*\*Estimate:\*\*\s*(\d+)", body)
    if m_est:
        result["days"] = m_est.group(1)

    m_deps = re.search(r"\*\*Depends on:\*\*\s*([^\n\r]+)", body)
    if m_deps:
        raw_deps = m_deps.group(1).strip()
        if raw_deps.lower() in ("none", "-", "—"):
            result["deps"] = "None"
        else:
            result["deps"] = raw_deps

    m_branch = re.search(r"\*\*Branch:\*\*\s*`?([A-Za-z0-9_\-\/]+)`?", body)
    if m_branch:
        result["branch"] = m_branch.group(1).strip()

    return result


def sync_tasks(repo: str, token: str | None = None, dry_run: bool = False) -> None:
    """Sync issues from GitHub to docs/task.md and docs/task.html."""
    workspace_root = Path(__file__).resolve().parent.parent
    task_md_path = workspace_root / "docs" / "task.md"
    task_html_path = workspace_root / "docs" / "task.html"

    print(f"Connecting to GitHub: {repo}")
    issues = get_all_issues(repo, token)
    print(f"Total items fetched from GitHub: {len(issues)}")

    existing_tasks = parse_existing_task_md(task_md_path)
    print(f"Existing tasks parsed from task.md: {len(existing_tasks)}")

    # Map issue ID to task details
    synced_tasks: dict[str, dict[str, str]] = {}
    for iss in issues:
        if "pull_request" in iss:
            continue
        title = iss.get("title", "").strip()
        m = re.match(r"^(T\d+)\s*[-–—:]\s*(.+)$", title)
        if not m:
            continue

        tid = m.group(1)
        clean_title = m.group(2).strip()
        existing = existing_tasks.get(tid)

        # Sprint code
        milestone = iss.get("milestone")
        sprint_code = "SP00"
        if milestone and milestone.get("title"):
            m_sp = re.match(r"^(SP\d+)", milestone["title"].strip())
            if m_sp:
                sprint_code = m_sp.group(1)
        elif existing:
            sprint_code = existing["sprint"]

        status = determine_status(iss, existing["status"] if existing else None)
        owner = extract_owner(iss, existing["owner"] if existing else None)
        area = extract_area(iss, existing["area"] if existing else None)
        meta = extract_metadata_from_body(iss.get("body", ""), existing)

        branch = meta["branch"] or f"Task/{tid}-{clean_title.lower().replace(' ', '-')}"

        synced_tasks[tid] = {
            "id": tid,
            "sprint": sprint_code,
            "title": clean_title,
            "status": status,
            "owner": owner,
            "days": meta["days"],
            "deps": meta["deps"],
            "branch": branch,
            "area": area,
        }

    # Ensure all 95 tasks from existing_tasks are preserved even if not found in issues
    final_tasks = []
    all_ids = sorted(set(list(existing_tasks.keys()) + list(synced_tasks.keys())))
    for tid in all_ids:
        if tid in synced_tasks:
            final_tasks.append(synced_tasks[tid])
        else:
            final_tasks.append(existing_tasks[tid])

    print(f"Total synchronized tasks: {len(final_tasks)}")

    # Format markdown table
    task_rows = []
    for t in final_tasks:
        row = (
            f"| {t['id']} | {t['sprint']} | {t['title']} | {t['status']} | "
            f"{t['owner']} | {t['days']} | {t['deps']} | `{t['branch']}` | {t['area']} |"
        )
        task_rows.append(row)

    task_table_content = "\n".join(task_rows)

    # Update docs/task.md
    if task_md_path.is_file():
        md_text = task_md_path.read_text(encoding="utf-8")
        header_part = (
            md_text.split("## Tasks")[0]
            + "## Tasks\n\n| ID | Sprint | Task | Status | Owner | Days | Dependencies | Branch | Primary area |\n|---|---|---|---|---|---|---|---|---|\n"
        )
        new_md = header_part + task_table_content + "\n"

        if dry_run:
            print("--- DRY RUN: task.md preview (first 5 tasks) ---")
            print("\n".join(task_rows[:5]))
        else:
            task_md_path.write_text(new_md, encoding="utf-8")
            print(f"Updated {task_md_path}")

    # Update docs/task.html FALLBACK_MD
    if task_html_path.is_file():
        html_text = task_html_path.read_text(encoding="utf-8")
        # Extract Sprint table from existing FALLBACK_MD
        m_fb = re.search(r"const FALLBACK_MD = `([\s\S]*?)`;", html_text)
        if m_fb:
            fb_content = m_fb.group(1).strip()
            sprint_lines = [
                l
                for l in fb_content.splitlines()
                if re.match(r"^\|\s*SP\d+", l.strip())
            ]
            sprint_part = "\n".join(sprint_lines)

            # Build escaped task rows for template literal (escape backticks)
            html_task_rows = []
            for t in final_tasks:
                row = (
                    f"| {t['id']} | {t['sprint']} | {t['title']} | {t['status']} | "
                    f"{t['owner']} | {t['days']} | {t['deps']} | \\`{t['branch']}\\` | {t['area']} |"
                )
                html_task_rows.append(row)

            new_fallback_md = sprint_part + "\n\n" + "\n".join(html_task_rows)
            new_html = re.sub(
                r"const FALLBACK_MD = `[\s\S]*?`;",
                f"const FALLBACK_MD = `\n{new_fallback_md}\n`;",
                html_text,
            )
            if not dry_run:
                task_html_path.write_text(new_html, encoding="utf-8")
                print(f"Updated FALLBACK_MD in {task_html_path}")


def main() -> None:
    repo = os.environ.get("GITHUB_REPOSITORY") or REPO_DEFAULT
    token = os.environ.get("GITHUB_TOKEN")
    dry_run = "--dry-run" in sys.argv
    try:
        sync_tasks(repo, token, dry_run=dry_run)
    except urllib.error.URLError as e:
        print(f"GitHub API Error: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
