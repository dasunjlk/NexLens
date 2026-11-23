"""Opt-in live reachability checks for product metadata providers.

Run from the development network with:
    python3 backend/tests/smoke/smoke_test.py --region <development-region>
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from urllib.parse import urlencode

import requests

MAX_RESPONSE_BYTES = 64 * 1024
TERMS_REFERENCE = "docs/references/product-api-terms.md"
RATE_LIMIT_HEADERS = (
    "ratelimit-limit",
    "ratelimit-remaining",
    "ratelimit-reset",
    "x-ratelimit-limit",
    "x-ratelimit-remaining",
    "x-ratelimit-reset",
    "retry-after",
)

_off_query = urlencode({"fields": "code,product_name"})
_openlibrary_query = urlencode(
    {"isbn": "0451526538", "fields": "key,title,author_name,isbn", "limit": 1}
)
SERVICES = (
    {
        "name": "open_food_facts",
        "endpoint": f"https://world.openfoodfacts.org/api/v3/product/3017620422003?{_off_query}",
    },
    {
        "name": "open_library",
        "endpoint": f"https://openlibrary.org/search.json?{_openlibrary_query}",
    },
)


def _response_headers(headers: Any) -> dict[str, str]:
    found = {name.lower(): value for name, value in headers.items()}
    return {
        name: found[name]
        for name in RATE_LIMIT_HEADERS
        if name in found
    }


def probe_service(
    name: str, endpoint: str, user_agent: str, timeout: float
) -> dict[str, Any]:
    """Make one read-only request and return status and quota-header evidence."""
    started = time.monotonic()
    result: dict[str, Any] = {
        "service": name,
        "endpoint": endpoint.split("?", maxsplit=1)[0],
        "reachable": False,
        "http_status": None,
        "content_type": None,
        "response_is_json_object": False,
        "elapsed_ms": None,
        "rate_limit_headers": {},
        "error": None,
    }

    try:
        with requests.get(
            endpoint,
            headers={"Accept": "application/json", "User-Agent": user_agent},
            timeout=timeout,
            stream=True,
        ) as response:
            result["http_status"] = response.status_code
            result["content_type"] = response.headers.get("Content-Type")
            result["rate_limit_headers"] = _response_headers(response.headers)
            body = bytearray()
            if 200 <= response.status_code < 300:
                for chunk in response.iter_content(chunk_size=8192):
                    body.extend(chunk)
                    if len(body) > MAX_RESPONSE_BYTES:
                        break
                if len(body) <= MAX_RESPONSE_BYTES:
                    try:
                        result["response_is_json_object"] = isinstance(
                            json.loads(body), dict
                        )
                    except (json.JSONDecodeError, UnicodeDecodeError):
                        pass
            result["reachable"] = (
                200 <= response.status_code < 300
                and result["response_is_json_object"]
            )
            if not result["reachable"]:
                result["error"] = (
                    "Expected a 2xx response with a JSON object; "
                    f"received HTTP {response.status_code}."
                )
    except requests.RequestException as exc:
        result["error"] = f"{type(exc).__name__}: {exc}"
    finally:
        result["elapsed_ms"] = round((time.monotonic() - started) * 1000, 1)

    return result


def build_report(region: str | None, user_agent: str, timeout: float) -> dict[str, Any]:
    results = [
        probe_service(service["name"], service["endpoint"], user_agent, timeout)
        for service in SERVICES
    ]
    return {
        "checked_at_utc": datetime.now(timezone.utc).isoformat(),
        "development_region": region,
        "region_note": (
            "The probe uses this process's network egress. This operator-supplied label "
            "is not independently verified."
            if region
            else "The probe uses this process's network egress; no region was supplied "
            "or inferred."
        ),
        "terms_reference": TERMS_REFERENCE,
        "all_reachable": all(result["reachable"] for result in results),
        "results": results,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--region",
        default=os.getenv("NEXLENS_DEV_REGION"),
        help=(
            "Operator-supplied label for the development network egress "
            "(not independently verified; or set NEXLENS_DEV_REGION)."
        ),
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=10.0,
        help="Per-provider timeout in seconds (default: 10).",
    )
    parser.add_argument(
        "--output",
        type=Path,
        help="Optional path for a JSON report; otherwise print to stdout.",
    )
    args = parser.parse_args(argv)
    if args.timeout <= 0:
        parser.error("--timeout must be greater than zero.")

    contact = os.getenv("NEXLENS_SMOKE_CONTACT")
    user_agent = "NexLensSmokeTest/0.1"
    if contact:
        user_agent = f"{user_agent} ({contact})"

    report = build_report(args.region, user_agent, args.timeout)
    rendered = json.dumps(report, indent=2)
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(f"{rendered}\n", encoding="utf-8")
        print(f"Smoke report written to {args.output}")
        print(f"All providers reachable: {report['all_reachable']}")
    else:
        print(rendered)
    return 0 if report["all_reachable"] else 1


if __name__ == "__main__":
    sys.exit(main())
