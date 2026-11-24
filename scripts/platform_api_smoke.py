#!/usr/bin/env python3
"""Smoke-check optional NexLens platform service configuration."""

import argparse
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from dataclasses import asdict, dataclass
from datetime import UTC, datetime
from typing import Any

PLANTNET_PROJECTS_URL = "https://my-api.plantnet.org/v2/projects"
GEMINI_MODELS_URL = "https://generativelanguage.googleapis.com/v1beta/models"
DEFAULT_USER_AGENT = "NexLens/0.1 (SP00 platform API smoke check)"


@dataclass
class PlatformSmokeResult:
    provider: str
    configured: bool
    reachable: bool
    status: int | None
    valid_response: bool
    elapsed_ms: int
    limits: dict[str, str]
    error: str | None = None


def _environment() -> dict[str, str]:
    names = (
        "PLANTNET_API_KEY",
        "GEMINI_API_KEY",
        "SUPABASE_URL",
        "SUPABASE_ANON_KEY",
        "BACKEND_BASE_URL",
    )
    return {
        name: value.strip()
        for name in names
        if (value := os.environ.get(name)) and value.strip()
    }


def _limit_headers(headers: Any) -> dict[str, str]:
    result: dict[str, str] = {}
    if headers is None:
        return result
    for name, value in headers.items():
        normalized = name.lower()
        if normalized.startswith(("x-ratelimit", "ratelimit")) or normalized in {
            "retry-after",
            "cf-ray",
        }:
            result[name] = value
    return result


def _request(
    provider: str,
    url: str,
    timeout: float,
    headers: dict[str, str] | None = None,
) -> PlatformSmokeResult:
    started = datetime.now(UTC)
    request_headers = {"Accept": "application/json", "User-Agent": DEFAULT_USER_AGENT}
    if headers:
        request_headers.update(headers)
    request = urllib.request.Request(url, headers=request_headers)

    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            body = response.read()
            status = response.status
            response_headers = response.headers
        elapsed = int((datetime.now(UTC) - started).total_seconds() * 1000)

        valid_response = False
        try:
            valid_response = isinstance(json.loads(body), dict)
        except (json.JSONDecodeError, UnicodeDecodeError):
            pass

        return PlatformSmokeResult(
            provider=provider,
            configured=True,
            reachable=True,
            status=status,
            valid_response=valid_response,
            elapsed_ms=elapsed,
            limits=_limit_headers(response_headers),
        )
    except urllib.error.HTTPError as exc:
        elapsed = int((datetime.now(UTC) - started).total_seconds() * 1000)
        return PlatformSmokeResult(
            provider=provider,
            configured=True,
            reachable=True,
            status=exc.code,
            valid_response=False,
            elapsed_ms=elapsed,
            limits=_limit_headers(exc.headers),
            error=f"HTTP {exc.code}",
        )
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        elapsed = int((datetime.now(UTC) - started).total_seconds() * 1000)
        return PlatformSmokeResult(
            provider=provider,
            configured=True,
            reachable=False,
            status=None,
            valid_response=False,
            elapsed_ms=elapsed,
            limits={},
            error=str(exc),
        )


def smoke_plantnet(
    timeout: float = 10.0,
    environment: dict[str, str] | None = None,
) -> PlatformSmokeResult:
    config = environment if environment is not None else _environment()
    api_key = config.get("PLANTNET_API_KEY")
    if not api_key:
        return _unconfigured("Pl@ntNet")

    url = f"{PLANTNET_PROJECTS_URL}" f"?api-key={urllib.parse.quote(api_key, safe='')}"
    return _request("Pl@ntNet", url, timeout)


def smoke_gemini(
    timeout: float = 10.0,
    environment: dict[str, str] | None = None,
) -> PlatformSmokeResult:
    config = environment if environment is not None else _environment()
    api_key = config.get("GEMINI_API_KEY")
    if not api_key:
        return _unconfigured("Gemini")

    url = f"{GEMINI_MODELS_URL}?key={urllib.parse.quote(api_key, safe='')}"
    return _request("Gemini", url, timeout)


def smoke_supabase(
    timeout: float = 10.0,
    environment: dict[str, str] | None = None,
) -> PlatformSmokeResult:
    config = environment if environment is not None else _environment()
    supabase_url = config.get("SUPABASE_URL")
    anon_key = config.get("SUPABASE_ANON_KEY")
    if not supabase_url or not anon_key:
        return _unconfigured("Supabase")

    url = f"{supabase_url.rstrip('/')}/rest/v1/"
    return _request(
        "Supabase",
        url,
        timeout,
        {
            "apikey": anon_key,
            "Authorization": f"Bearer {anon_key}",
        },
    )


def smoke_hosting(
    timeout: float = 10.0,
    environment: dict[str, str] | None = None,
) -> PlatformSmokeResult:
    config = environment if environment is not None else _environment()
    base_url = config.get("BACKEND_BASE_URL")
    if not base_url:
        return _unconfigured("Backend hosting")

    url = f"{base_url.rstrip('/')}/health"
    return _request("Backend hosting", url, timeout)


def _unconfigured(provider: str) -> PlatformSmokeResult:
    return PlatformSmokeResult(
        provider=provider,
        configured=False,
        reachable=False,
        status=None,
        valid_response=False,
        elapsed_ms=0,
        limits={},
    )


def run_smoke_checks(
    timeout: float = 10.0,
    environment: dict[str, str] | None = None,
) -> list[PlatformSmokeResult]:
    return [
        smoke_plantnet(timeout, environment),
        smoke_gemini(timeout, environment),
        smoke_supabase(timeout, environment),
        smoke_hosting(timeout, environment),
    ]


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Check optional NexLens platform service configuration"
    )
    parser.add_argument("--timeout", type=float, default=10.0)
    args = parser.parse_args()

    report = {
        "checked_at": datetime.now(UTC).isoformat(),
        "providers": [
            asdict(result) for result in run_smoke_checks(timeout=args.timeout)
        ],
    }
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
