#!/usr/bin/env python3
"""Smoke-check the external product data APIs used by NexLens."""

import argparse
import json
import sys
import urllib.error
import urllib.request
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from typing import Dict, Iterable, Optional


OPEN_FOOD_FACTS_URL = (
    "https://world.openfoodfacts.org/api/v2/product/3017620422003.json"
)
OPEN_LIBRARY_URL = "https://openlibrary.org/isbn/9780140328721.json"
DEFAULT_USER_AGENT = "NexLens/0.1 (SP00 API smoke check)"


@dataclass
class SmokeResult:
    provider: str
    url: str
    reachable: bool
    status: Optional[int]
    valid_response: bool
    elapsed_ms: int
    licence: str
    terms_url: str
    limits: Dict[str, str]
    error: Optional[str] = None


def _limit_headers(headers: Dict[str, str]) -> Dict[str, str]:
    result: Dict[str, str] = {}
    for name, value in headers.items():
        normalized = name.lower()
        if (
            normalized.startswith("x-ratelimit")
            or normalized.startswith("ratelimit")
            or normalized in {"retry-after", "cf-ray"}
        ):
            result[name] = value
    return result


def _request(url: str, timeout: float, user_agent: str) -> SmokeResult:
    started = datetime.now(timezone.utc)
    request = urllib.request.Request(
        url,
        headers={
            "Accept": "application/json",
            "User-Agent": user_agent,
        },
    )

    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            body = response.read()
            status = response.status
            headers = {key: value for key, value in response.headers.items()}
        elapsed = int(
            (datetime.now(timezone.utc) - started).total_seconds() * 1000
        )

        valid_response = False
        try:
            payload = json.loads(body)
            valid_response = isinstance(payload, dict)
        except (json.JSONDecodeError, UnicodeDecodeError):
            payload = None

        provider = "Open Food Facts" if "openfoodfacts" in url else "Open Library"
        licence = (
            "ODbL 1.0 database; individual data fields have provider data licences"
            if provider == "Open Food Facts"
            else "Open Library data under the applicable provider and source licences"
        )
        terms_url = (
            "https://world.openfoodfacts.org/terms-of-use"
            if provider == "Open Food Facts"
            else "https://openlibrary.org/developers/api"
        )
        return SmokeResult(
            provider=provider,
            url=url,
            reachable=True,
            status=status,
            valid_response=valid_response,
            elapsed_ms=elapsed,
            licence=licence,
            terms_url=terms_url,
            limits=_limit_headers(headers),
        )
    except urllib.error.HTTPError as exc:
        elapsed = int(
            (datetime.now(timezone.utc) - started).total_seconds() * 1000
        )
        headers = {key: value for key, value in exc.headers.items()}
        provider = "Open Food Facts" if "openfoodfacts" in url else "Open Library"
        return SmokeResult(
            provider=provider,
            url=url,
            reachable=True,
            status=exc.code,
            valid_response=False,
            elapsed_ms=elapsed,
            licence=(
                "ODbL 1.0 database; individual data fields have provider data licences"
                if provider == "Open Food Facts"
                else "Open Library data under the applicable provider and source licences"
            ),
            terms_url=(
                "https://world.openfoodfacts.org/terms-of-use"
                if provider == "Open Food Facts"
                else "https://openlibrary.org/developers/api"
            ),
            limits=_limit_headers(headers),
            error=f"HTTP {exc.code}",
        )
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        elapsed = int(
            (datetime.now(timezone.utc) - started).total_seconds() * 1000
        )
        provider = "Open Food Facts" if "openfoodfacts" in url else "Open Library"
        return SmokeResult(
            provider=provider,
            url=url,
            reachable=False,
            status=None,
            valid_response=False,
            elapsed_ms=elapsed,
            licence=(
                "ODbL 1.0 database; individual data fields have provider data licences"
                if provider == "Open Food Facts"
                else "Open Library data under the applicable provider and source licences"
            ),
            terms_url=(
                "https://world.openfoodfacts.org/terms-of-use"
                if provider == "Open Food Facts"
                else "https://openlibrary.org/developers/api"
            ),
            limits={},
            error=str(exc),
        )


def smoke_open_food_facts(
    timeout: float = 10.0, user_agent: str = DEFAULT_USER_AGENT
) -> SmokeResult:
    return _request(OPEN_FOOD_FACTS_URL, timeout, user_agent)


def smoke_open_library(
    timeout: float = 10.0, user_agent: str = DEFAULT_USER_AGENT
) -> SmokeResult:
    return _request(OPEN_LIBRARY_URL, timeout, user_agent)


def run_smoke_checks(
    timeout: float = 10.0, user_agent: str = DEFAULT_USER_AGENT
) -> Iterable[SmokeResult]:
    yield smoke_open_food_facts(timeout, user_agent)
    yield smoke_open_library(timeout, user_agent)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Check Open Food Facts and Open Library reachability"
    )
    parser.add_argument("--timeout", type=float, default=10.0)
    parser.add_argument("--user-agent", default=DEFAULT_USER_AGENT)
    args = parser.parse_args()

    results = list(run_smoke_checks(args.timeout, args.user_agent))
    report = {
        "checked_at": datetime.now(timezone.utc).isoformat(),
        "providers": [asdict(result) for result in results],
    }
    print(json.dumps(report, indent=2))

    return 0 if all(
        result.reachable and result.status is not None and 200 <= result.status < 300
        for result in results
    ) else 1


if __name__ == "__main__":
    sys.exit(main())
