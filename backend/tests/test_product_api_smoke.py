import json
import sys
import unittest
import urllib.error
from io import BytesIO
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import product_api_smoke


class FakeResponse:
    def __init__(self, payload, status=200, headers=None):
        self.payload = payload
        self.status = status
        self.headers = headers or {}

    def read(self):
        return json.dumps(self.payload).encode("utf-8")

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        return False


class ProductApiSmokeTests(unittest.TestCase):
    def test_requests_include_json_accept_and_user_agent(self):
        response = FakeResponse({"title": "Test book"})
        captured_request = None

        def fake_urlopen(request, timeout):
            nonlocal captured_request
            captured_request = request
            return response

        target = product_api_smoke.urllib.request
        with patch.object(target, "urlopen", side_effect=fake_urlopen):
            product_api_smoke.smoke_open_library(timeout=5)

        self.assertEqual(captured_request.get_header("Accept"), "application/json")
        self.assertEqual(
            captured_request.get_header("User-agent"),
            product_api_smoke.DEFAULT_USER_AGENT,
        )

    def test_open_food_facts_smoke_accepts_json_response(self):
        response = FakeResponse(
            {"product": {"product_name": "Test"}},
            headers={"X-RateLimit-Remaining": "100"},
        )
        target = product_api_smoke.urllib.request

        with patch.object(target, "urlopen", return_value=response):
            result = product_api_smoke.smoke_open_food_facts()

        self.assertTrue(result.reachable)
        self.assertEqual(result.status, 200)
        self.assertTrue(result.valid_response)
        self.assertEqual(result.limits["X-RateLimit-Remaining"], "100")

    def test_open_library_smoke_accepts_json_response(self):
        response = FakeResponse({"title": "Test book"})
        target = product_api_smoke.urllib.request

        with patch.object(target, "urlopen", return_value=response):
            result = product_api_smoke.smoke_open_library()

        self.assertTrue(result.reachable)
        self.assertEqual(result.status, 200)
        self.assertTrue(result.valid_response)
        self.assertEqual(result.provider, "Open Library")

    def test_http_error_is_reported_as_reachable(self):
        error = urllib.error.HTTPError(
            product_api_smoke.OPEN_LIBRARY_URL,
            429,
            "Too Many Requests",
            {"Retry-After": "60"},
            BytesIO(),
        )
        target = product_api_smoke.urllib.request

        with patch.object(target, "urlopen", side_effect=error):
            result = product_api_smoke.smoke_open_library()

        self.assertTrue(result.reachable)
        self.assertEqual(result.status, 429)
        self.assertEqual(result.error, "HTTP 429")
        self.assertEqual(result.limits["Retry-After"], "60")


if __name__ == "__main__":
    unittest.main()
