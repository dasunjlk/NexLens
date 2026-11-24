"""Offline tests for the live provider smoke-check utility."""

import json
import unittest
from typing import Self
from unittest.mock import Mock, patch

import requests
from smoke_test import build_report, probe_service


class FakeResponse:
    def __init__(
        self,
        body: bytes,
        status_code: int = 200,
        headers: dict[str, str] | None = None,
    ) -> None:
        self.body = body
        self.status_code = status_code
        self.headers = headers or {
            "Content-Type": "application/json",
            "RateLimit-Remaining": "14",
        }

    def __enter__(self) -> Self:
        return self

    def __exit__(self, *_args: object) -> None:
        return None

    def iter_content(self, chunk_size: int = 8192) -> list[bytes]:
        return [
            self.body[index : index + chunk_size]
            for index in range(0, len(self.body), chunk_size)
        ]


class SmokeProbeTests(unittest.TestCase):
    @patch("smoke_test.probe_service", return_value={"reachable": True})
    def test_region_is_reported_as_an_unverified_label(self, _probe: Mock) -> None:
        report = build_report("dev-region-1", "test", 1)

        self.assertEqual(report["development_region"], "dev-region-1")
        self.assertIn("not independently verified", report["region_note"])

    @patch("smoke_test.requests.get")
    def test_records_success_and_rate_limit_headers(self, get: Mock) -> None:
        get.return_value = FakeResponse(json.dumps({"ok": True}).encode())

        result = probe_service("provider", "https://example.test/api", "test", 1)

        self.assertTrue(result["reachable"])
        self.assertEqual(result["http_status"], 200)
        self.assertEqual(result["rate_limit_headers"], {"ratelimit-remaining": "14"})

    @patch("smoke_test.requests.get")
    def test_non_json_success_is_not_reachable(self, get: Mock) -> None:
        get.return_value = FakeResponse(b"not-json")

        result = probe_service("provider", "https://example.test/api", "test", 1)

        self.assertFalse(result["reachable"])
        self.assertEqual(result["http_status"], 200)

    @patch("smoke_test.requests.get")
    def test_http_error_records_retry_after(self, get: Mock) -> None:
        get.return_value = FakeResponse(
            b"",
            status_code=429,
            headers={
                "Content-Type": "application/json",
                "Retry-After": "30",
            },
        )

        result = probe_service("provider", "https://example.test/api", "test", 1)

        self.assertFalse(result["reachable"])
        self.assertEqual(result["http_status"], 429)
        self.assertEqual(result["rate_limit_headers"], {"retry-after": "30"})

    @patch("smoke_test.requests.get", side_effect=requests.ConnectionError("offline"))
    def test_transport_error_is_reported(self, _get: Mock) -> None:
        result = probe_service("provider", "https://example.test/api", "test", 1)

        self.assertFalse(result["reachable"])
        self.assertIn("ConnectionError", result["error"])


if __name__ == "__main__":
    unittest.main()
