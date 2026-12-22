"""Unit tests for scripts/sync_github_tasks.py."""

from __future__ import annotations

import sys
from pathlib import Path

# Add project root to sys.path so scripts can be imported
sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent))

from scripts.sync_github_tasks import (  # type: ignore[import-not-found]
    determine_status,
    extract_area,
    extract_metadata_from_body,
    extract_owner,
)


def test_determine_status_closed() -> None:
    issue = {"state": "closed", "labels": []}
    assert determine_status(issue, None) == "Done"
    assert determine_status(issue, "Blocked") == "Done"


def test_determine_status_open_with_labels() -> None:
    assert (
        determine_status(
            {"state": "open", "labels": [{"name": "status: in-progress"}]}, "Blocked"
        )
        == "InProgress"
    )
    assert (
        determine_status(
            {"state": "open", "labels": [{"name": "status: review"}]}, "Blocked"
        )
        == "Review"
    )
    assert (
        determine_status(
            {"state": "open", "labels": [{"name": "status: ready"}]}, "Blocked"
        )
        == "Ready"
    )
    assert (
        determine_status(
            {"state": "open", "labels": [{"name": "status: blocked"}]}, "Ready"
        )
        == "Blocked"
    )


def test_determine_status_fallback_to_existing() -> None:
    assert (
        determine_status({"state": "open", "labels": [{"name": "type:task"}]}, "Ready")
        == "Ready"
    )
    assert determine_status({"state": "open", "labels": []}, None) == "Blocked"


def test_extract_owner_from_label_and_body() -> None:
    issue_label = {"labels": [{"name": "owner:Pawani"}], "body": ""}
    assert extract_owner(issue_label, None) == "Pawani"

    issue_label_varmina = {"labels": [{"name": "owner:Varmina"}], "body": ""}
    assert extract_owner(issue_label_varmina, None) == "Varminsiva"

    issue_body = {"labels": [], "body": "**Task:** Test\n**Owner:** Dasun\n"}
    assert extract_owner(issue_body, None) == "Dasun"

    issue_assignee = {
        "labels": [],
        "body": "",
        "assignees": [{"login": "isirabhanuka"}],
    }
    assert extract_owner(issue_assignee, None) == "Isira"


def test_extract_area() -> None:
    issue = {"labels": [{"name": "area:mobile-app-shell"}]}
    assert extract_area(issue, None) == "Mobile app shell"


def test_extract_metadata_from_body() -> None:
    body = (
        "**Task:** Router contract\n"
        "**Estimate:** 3 day(s)\n"
        "**Depends on:** T005, T014 (SS)\n"
        "**Branch:** `Task/T007-router-contract`\n"
    )
    res = extract_metadata_from_body(body, None)
    assert res["days"] == "3"
    assert res["deps"] == "T005, T014 (SS)"
    assert res["branch"] == "Task/T007-router-contract"
