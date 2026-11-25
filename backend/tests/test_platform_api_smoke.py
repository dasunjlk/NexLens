import importlib
import json
import sys
import unittest
import urllib.error
import urllib.request
from email.message import Message
from io import BytesIO
from pathlib import Path
from typing import Any, Literal, Self
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

platform_api_smoke: Any = importlib.import_module("platform_api_smoke")


class FakeResponse:
    def __init__(
        self,
        payload: dict[str, object],
        status: int = 200,
        headers: dict[str, str] | None = None,
    ) -> None:
        self.payload = payload
        self.status = status
        self.headers = headers or {}

    def read(self) -> bytes:
        return json.dumps(self.payload).encode("utf-8")

    def __enter__(self) -> Self:
        return self

    def __exit__(
        self,
        exc_type: object,
        exc_value: object,
        traceback: object,
    ) -> Literal[False]:
        return False


class PlatformApiSmokeTests(unittest.TestCase):
    def test_all_providers_unconfigured_without_network_calls(self) -> None:
        with patch.object(platform_api_smoke.urllib.request, "urlopen") as urlopen_mock:
            results = platform_api_smoke.run_smoke_checks(
                environment={},
            )

        self.assertEqual(len(results), 4)
        self.assertTrue(all(result.configured is False for result in results))
        urlopen_mock.assert_not_called()

    def test_plantnet_configured_http_200(self) -> None:
        response = FakeResponse(
            {"projects": []},
            headers={"X-RateLimit-Remaining": "42"},
        )

        with patch.object(
            platform_api_smoke.urllib.request,
            "urlopen",
            return_value=response,
        ):
            result = platform_api_smoke.smoke_plantnet(
                environment={"PLANTNET_API_KEY": "test-key"},
            )

        self.assertTrue(result.configured)
        self.assertTrue(result.reachable)
        self.assertEqual(result.status, 200)
        self.assertTrue(result.valid_response)
        self.assertEqual(result.limits["X-RateLimit-Remaining"], "42")

    def test_gemini_configured_http_200(self) -> None:
        response = FakeResponse({"models": []})

        with patch.object(
            platform_api_smoke.urllib.request,
            "urlopen",
            return_value=response,
        ):
            result = platform_api_smoke.smoke_gemini(
                environment={"GEMINI_API_KEY": "test-key"},
            )

        self.assertTrue(result.configured)
        self.assertEqual(result.status, 200)
        self.assertTrue(result.valid_response)

    def test_supabase_requires_url_and_anon_key(self) -> None:
        incomplete = platform_api_smoke.smoke_supabase(
            environment={"SUPABASE_URL": "https://example.supabase.co"},
        )
        self.assertFalse(incomplete.configured)

        response = FakeResponse({"message": "ok"})
        with patch.object(
            platform_api_smoke.urllib.request,
            "urlopen",
            return_value=response,
        ):
            complete = platform_api_smoke.smoke_supabase(
                environment={
                    "SUPABASE_URL": "https://example.supabase.co",
                    "SUPABASE_ANON_KEY": "test-anon-key",
                },
            )

        self.assertTrue(complete.configured)
        self.assertEqual(complete.status, 200)

    def test_hosting_uses_health_endpoint(self) -> None:
        response = FakeResponse({"status": "ok"})
        captured_url = ""

        def fake_urlopen(
            request: urllib.request.Request,
            timeout: float,
        ) -> FakeResponse:
            del timeout
            nonlocal captured_url
            captured_url = request.full_url
            return response

        with patch.object(
            platform_api_smoke.urllib.request,
            "urlopen",
            side_effect=fake_urlopen,
        ):
            result = platform_api_smoke.smoke_hosting(
                environment={"BACKEND_BASE_URL": "https://backend.example.com"},
            )

        self.assertTrue(result.configured)
        self.assertEqual(
            captured_url,
            "https://backend.example.com/health",
        )

    def test_http_401_403_and_429_are_reported(self) -> None:
        for status in (401, 403, 429):
            with self.subTest(status=status):
                headers = Message()
                headers["Retry-After"] = "60"
                error = urllib.error.HTTPError(
                    "https://example.invalid",
                    status,
                    "Provider response",
                    headers,
                    BytesIO(),
                )
                with patch.object(
                    platform_api_smoke.urllib.request,
                    "urlopen",
                    side_effect=error,
                ):
                    result = platform_api_smoke.smoke_gemini(
                        environment={"GEMINI_API_KEY": "test-key"},
                    )

                self.assertTrue(result.configured)
                self.assertTrue(result.reachable)
                self.assertEqual(result.status, status)
                self.assertEqual(result.error, f"HTTP {status}")
                self.assertEqual(result.limits["Retry-After"], "60")

    def test_timeout_is_reported_without_secret_data(self) -> None:
        with patch.object(
            platform_api_smoke.urllib.request,
            "urlopen",
            side_effect=TimeoutError("network timeout"),
        ):
            result = platform_api_smoke.smoke_plantnet(
                environment={"PLANTNET_API_KEY": "test-key"},
            )

        self.assertTrue(result.configured)
        self.assertFalse(result.reachable)
        self.assertIsNone(result.status)
        self.assertIn("network timeout", result.error or "")


if __name__ == "__main__":
    unittest.main()
