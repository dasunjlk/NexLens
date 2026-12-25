import asyncio
import sys
from pathlib import Path
from typing import Any

import httpx
import pytest
from fastapi import HTTPException
from fastapi.testclient import TestClient
from pydantic import SecretStr, ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.config import ProxySettings, get_settings
from app.main import create_app
from app.schemas import (
    GeminiGenerateRequest,
    HealthResponse,
    ProxyErrorCode,
    ProxyErrorResponse,
)
from app.services.auth import (
    AuthenticatedUser,
    extract_bearer_token,
    require_authenticated_user,
    verify_supabase_token,
)
from app.services.rate_limit import SlidingWindowRateLimiter


def make_settings(**overrides: Any) -> ProxySettings:
    values: dict[str, Any] = {
        "gemini_api_key": SecretStr("test-gemini-secret"),
        "supabase_url": "https://project.supabase.example",
        "supabase_anon_key": SecretStr("test-anon-secret"),
        "rate_limit_requests_per_minute": 30,
    }
    values.update(overrides)
    return ProxySettings(**values)


def application_with_user(
    settings: ProxySettings | None = None,
    *,
    gemini_client: Any = None,
    rate_limiter: SlidingWindowRateLimiter | None = None,
) -> TestClient:
    application = create_app(
        settings=settings or make_settings(),
        gemini_client=gemini_client,
        rate_limiter=rate_limiter,
    )
    application.dependency_overrides[require_authenticated_user] = lambda: (
        AuthenticatedUser(user_id="user-123")
    )
    return TestClient(application)


def test_settings_load_environment_and_keep_secrets_masked(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("GEMINI_API_KEY", "env-gemini-secret")
    monkeypatch.setenv("GEMINI_MODEL", "gemini-env-model")
    monkeypatch.setenv("PLANTNET_API_KEY", "env-plant-secret")
    monkeypatch.setenv("SUPABASE_URL", "https://env.supabase.example")
    monkeypatch.setenv("SUPABASE_ANON_KEY", "env-anon-secret")
    monkeypatch.setenv("ENVIRONMENT", "test")
    get_settings.cache_clear()
    try:
        settings = get_settings()
    finally:
        get_settings.cache_clear()

    assert settings.gemini_api_key is not None
    assert settings.gemini_api_key.get_secret_value() == "env-gemini-secret"
    assert str(settings.gemini_api_key) == "**********"
    assert settings.gemini_model == "gemini-env-model"
    assert settings.gemini_timeout_seconds == 15.0
    assert settings.gemini_max_retries == 1
    assert settings.plantnet_api_key is not None
    assert settings.supabase_url is not None
    assert settings.supabase_anon_key is not None
    assert settings.rate_limit_requests_per_minute == 30
    assert settings.environment == "test"


def test_settings_defaults_and_validate_bounds() -> None:
    settings = ProxySettings.model_construct()
    assert settings.gemini_model == "gemini-2.5-flash"
    assert settings.gemini_timeout_seconds == 15.0
    assert settings.gemini_max_retries == 1
    assert settings.rate_limit_requests_per_minute == 30

    with pytest.raises(ValidationError):
        ProxySettings(gemini_timeout_seconds=0)
    with pytest.raises(ValidationError):
        ProxySettings(gemini_max_retries=-1)
    with pytest.raises(ValidationError):
        ProxySettings(gemini_base_url="http://insecure.example")


def test_bearer_token_extraction_rejects_malformed_headers() -> None:
    assert extract_bearer_token("Bearer access-token") == "access-token"
    assert extract_bearer_token("bEaReR access-token") == "access-token"

    for authorization in (None, "", "Basic access-token", "Bearer", "Bearer a b"):
        with pytest.raises(HTTPException) as error:
            extract_bearer_token(authorization)
        assert error.value.status_code == 401


def test_supabase_token_verification_sends_expected_headers() -> None:
    captured: dict[str, Any] = {}

    def handler(request: httpx.Request) -> httpx.Response:
        captured["request"] = request
        return httpx.Response(200, json={"id": "verified-user", "email": "private"})

    user = asyncio.run(
        verify_supabase_token(
            "user-access-token",
            make_settings(),
            transport=httpx.MockTransport(handler),
        )
    )

    request = captured["request"]
    assert request.url.path == "/auth/v1/user"
    assert request.headers["Authorization"] == "Bearer user-access-token"
    assert request.headers["apikey"] == "test-anon-secret"
    assert request.extensions["timeout"]["read"] == 10.0
    assert user == AuthenticatedUser(user_id="verified-user")


def test_supabase_verification_handles_invalid_and_unavailable_responses() -> None:
    settings = make_settings()
    for status_code, expected_status in ((401, 401), (500, 503)):

        def response_for_status(
            request: httpx.Request,
            status: int = status_code,
        ) -> httpx.Response:
            return httpx.Response(status)

        with pytest.raises(HTTPException) as error:
            asyncio.run(
                verify_supabase_token(
                    "token",
                    settings,
                    transport=httpx.MockTransport(response_for_status),
                )
            )
        assert error.value.status_code == expected_status

    with pytest.raises(HTTPException) as malformed:
        asyncio.run(
            verify_supabase_token(
                "token",
                settings,
                transport=httpx.MockTransport(
                    lambda request: httpx.Response(200, json={"email": "private"})
                ),
            )
        )
    assert malformed.value.status_code == 502

    with pytest.raises(HTTPException) as unconfigured:
        asyncio.run(
            verify_supabase_token(
                "token",
                make_settings(supabase_url=None, supabase_anon_key=None),
            )
        )
    assert unconfigured.value.status_code == 503


def test_sliding_window_limiter_is_per_user_and_expires_old_requests() -> None:
    current_time = 100.0
    limiter = SlidingWindowRateLimiter(
        requests_per_window=2,
        window_seconds=60,
        clock=lambda: current_time,
    )

    assert limiter.try_acquire("user-a") is None
    assert limiter.try_acquire("user-a") is None
    assert limiter.try_acquire("user-a") == 60
    assert limiter.try_acquire("user-b") is None
    current_time += 60
    assert limiter.try_acquire("user-a") is None

    with pytest.raises(ValueError):
        limiter.try_acquire(" ")
    with pytest.raises(ValueError):
        SlidingWindowRateLimiter(requests_per_window=0)


def test_sliding_window_limiter_is_thread_safe() -> None:
    from concurrent.futures import ThreadPoolExecutor

    limiter = SlidingWindowRateLimiter(requests_per_window=20)
    with ThreadPoolExecutor(max_workers=16) as executor:
        results = list(executor.map(limiter.try_acquire, ["user"] * 100))

    assert sum(result is None for result in results) == 20


def test_health_endpoint_is_public_and_returns_safe_status() -> None:
    with TestClient(create_app(settings=make_settings())) as client:
        response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == HealthResponse().model_dump()


def test_gemini_endpoint_requires_auth_and_returns_standard_error() -> None:
    client = TestClient(create_app(settings=make_settings()))
    response = client.post(
        "/v1/gemini/generate",
        json={"prompt": "scrubbed prompt"},
    )

    assert response.status_code == 401
    body = ProxyErrorResponse.model_validate_json(response.text)
    assert body.code is ProxyErrorCode.UNAUTHORIZED
    assert "scrubbed prompt" not in response.text


def test_gemini_endpoint_validates_request_before_calling_provider() -> None:
    called = False

    class FakeGeminiClient:
        async def generate(self, request: GeminiGenerateRequest) -> Any:
            nonlocal called
            called = True
            raise AssertionError("invalid input must not reach Gemini")

    with application_with_user(gemini_client=FakeGeminiClient()) as client:
        response = client.post(
            "/v1/gemini/generate",
            json={
                "prompt": "scrubbed prompt",
                "image_base64": "aGVsbG8=",
            },
        )

    assert response.status_code == 422
    assert ProxyErrorResponse.model_validate_json(response.text).code is (
        ProxyErrorCode.INVALID_REQUEST
    )
    assert called is False


def test_gemini_endpoint_calls_client_and_enforces_per_user_limit() -> None:
    calls = 0

    class FakeGeminiClient:
        async def generate(
            self,
            request: GeminiGenerateRequest,
        ) -> dict[str, Any]:
            nonlocal calls
            calls += 1
            return {
                "text": "safe response",
                "parsed_json": None,
                "model": "gemini-test",
                "finish_reason": "STOP",
                "usage": {"total_tokens": 2},
            }

    limiter = SlidingWindowRateLimiter(requests_per_window=1)
    with application_with_user(
        gemini_client=FakeGeminiClient(),
        rate_limiter=limiter,
    ) as client:
        first = client.post(
            "/v1/gemini/generate",
            json={"prompt": "scrubbed prompt"},
        )
        second = client.post(
            "/v1/gemini/generate",
            json={"prompt": "second prompt"},
        )

    assert first.status_code == 200
    assert first.json()["text"] == "safe response"
    assert second.status_code == 429
    assert second.headers["Retry-After"]
    assert ProxyErrorResponse.model_validate_json(second.text).code is (
        ProxyErrorCode.RATE_LIMITED
    )
    assert calls == 1


def test_gemini_endpoint_maps_upstream_errors_without_details() -> None:
    from app.services.gemini_client import GeminiUnavailableError

    class FailingGeminiClient:
        async def generate(self, request: GeminiGenerateRequest) -> Any:
            raise GeminiUnavailableError()

    with application_with_user(gemini_client=FailingGeminiClient()) as client:
        response = client.post(
            "/v1/gemini/generate",
            json={"prompt": "sensitive prompt"},
        )

    assert response.status_code == 503
    assert ProxyErrorResponse.model_validate_json(response.text).code is (
        ProxyErrorCode.UPSTREAM_UNAVAILABLE
    )
    assert "sensitive prompt" not in response.text


def test_sliding_window_limiter_prunes_idle_keys() -> None:
    current_time = 100.0
    limiter = SlidingWindowRateLimiter(
        requests_per_window=2,
        window_seconds=60.0,
        clock=lambda: current_time,
    )

    assert limiter.try_acquire("idle-user-1") is None
    assert limiter.try_acquire("idle-user-2") is None
    assert set(limiter._requests.keys()) == {"idle-user-1", "idle-user-2"}

    current_time += 60.0
    assert limiter.try_acquire("active-user") is None
    assert set(limiter._requests.keys()) == {"active-user"}


def test_gemini_endpoint_rejects_oversized_image_base64() -> None:
    import base64

    called = False

    class FakeGeminiClient:
        async def generate(self, request: GeminiGenerateRequest) -> Any:
            nonlocal called
            called = True
            raise AssertionError("oversized input must not reach Gemini")

    oversized_b64 = base64.b64encode(b"x" * 90).decode("ascii")
    with application_with_user(
        settings=make_settings(max_image_base64_length=64),
        gemini_client=FakeGeminiClient(),
    ) as client:
        response = client.post(
            "/v1/gemini/generate",
            json={
                "prompt": "describe",
                "image_base64": oversized_b64,
                "image_mime_type": "image/jpeg",
            },
        )

    assert response.status_code == 413
    assert ProxyErrorResponse.model_validate_json(response.text).code is (
        ProxyErrorCode.INVALID_REQUEST
    )
    assert called is False
