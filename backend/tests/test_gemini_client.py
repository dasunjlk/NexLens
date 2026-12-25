import asyncio
import json
import sys
from pathlib import Path
from typing import Any

import httpx
import pytest
from pydantic import SecretStr, ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.config import ProxySettings
from app.schemas.proxy import GeminiGenerateRequest, GeminiGenerateResponse
from app.services.gemini_client import (
    GeminiClient,
    GeminiInvalidRequestError,
    GeminiInvalidResponseError,
    GeminiRateLimitError,
    GeminiTimeoutError,
    GeminiUnavailableError,
    to_gemini_response_schema,
)


def make_settings(**overrides: Any) -> ProxySettings:
    values: dict[str, Any] = {
        "gemini_api_key": SecretStr("test-gemini-secret"),
        "gemini_model": "gemini-test",
        "gemini_base_url": "https://generativelanguage.example/v1beta",
        "gemini_timeout_seconds": 2.5,
        "gemini_max_retries": 1,
    }
    values.update(overrides)
    return ProxySettings(**values)


def response_payload(
    text: str = "Gemini response",
    **extra: Any,
) -> dict[str, Any]:
    return {
        "candidates": [
            {
                "content": {"parts": [{"text": text}]},
                "finishReason": "STOP",
            }
        ],
        "modelVersion": "gemini-test-version",
        "usageMetadata": {
            "promptTokenCount": 4,
            "candidatesTokenCount": 3,
            "totalTokenCount": 7,
        },
        **extra,
    }


def make_client(
    handler: Any,
    settings: ProxySettings | None = None,
) -> GeminiClient:
    return GeminiClient(
        settings or make_settings(),
        transport_factory=lambda: httpx.MockTransport(handler),
    )


def test_generate_sends_secret_header_and_parses_response_without_logging(
    caplog: pytest.LogCaptureFixture,
) -> None:
    captured: dict[str, Any] = {}

    def handler(request: httpx.Request) -> httpx.Response:
        captured["request"] = request
        return httpx.Response(200, json=response_payload())

    client = make_client(handler)
    result = asyncio.run(
        client.generate(GeminiGenerateRequest(prompt="scrubbed question"))
    )

    request = captured["request"]
    assert str(request.url) == (
        "https://generativelanguage.example/v1beta/models/"
        "gemini-test:generateContent"
    )
    assert request.headers["x-goog-api-key"] == "test-gemini-secret"
    assert request.extensions["timeout"]["read"] == 2.5
    assert json.loads(request.content)["contents"][0]["parts"][0]["text"] == (
        "scrubbed question"
    )
    assert isinstance(result, GeminiGenerateResponse)
    assert result.text == "Gemini response"
    assert result.model == "gemini-test-version"
    assert result.finish_reason == "STOP"
    assert result.usage.total_tokens == 7
    assert "test-gemini-secret" not in caplog.text
    assert "scrubbed question" not in caplog.text


def test_generate_includes_image_system_instruction_and_generation_settings() -> None:
    captured: dict[str, Any] = {}

    def handler(request: httpx.Request) -> httpx.Response:
        captured["body"] = json.loads(request.content)
        return httpx.Response(200, json=response_payload())

    client = make_client(handler)
    request = GeminiGenerateRequest(
        prompt="Describe the scrubbed crop",
        system_instruction="Return concise information",
        image_base64="aGVsbG8=",
        image_mime_type="image/webp",
        temperature=0.2,
        max_output_tokens=128,
    )

    asyncio.run(client.generate(request))

    body = captured["body"]
    assert body["contents"][0]["parts"][1]["inline_data"] == {
        "mime_type": "image/webp",
        "data": "aGVsbG8=",
    }
    assert body["systemInstruction"]["parts"][0]["text"] == (
        "Return concise information"
    )
    assert body["generationConfig"] == {
        "temperature": 0.2,
        "maxOutputTokens": 128,
    }


def test_generate_enables_and_validates_structured_json_output() -> None:
    schema = {
        "type": "object",
        "properties": {"answer": {"type": "string"}},
        "required": ["answer"],
        "additionalProperties": False,
    }
    captured: dict[str, Any] = {}

    def handler(request: httpx.Request) -> httpx.Response:
        captured["body"] = json.loads(request.content)
        return httpx.Response(
            200,
            json=response_payload('{"answer":"42"}'),
        )

    result = asyncio.run(
        make_client(handler).generate(
            GeminiGenerateRequest(prompt="Solve", response_schema=schema)
        )
    )

    assert captured["body"]["generationConfig"] == {
        "responseMimeType": "application/json",
        "responseSchema": {
            "type": "object",
            "properties": {"answer": {"type": "string"}},
            "required": ["answer"],
        },
    }
    assert result.parsed_json == {"answer": "42"}


def test_to_gemini_response_schema_converts_nullable_unions() -> None:
    schema = {
        "type": "object",
        "additionalProperties": False,
        "properties": {
            "candidates": {
                "type": "array",
                "items": {
                    "type": "object",
                    "additionalProperties": False,
                    "properties": {
                        "label": {"type": ["string", "null"]},
                        "rationale": {"type": ["null", "string"]},
                    },
                },
            }
        },
    }

    converted = to_gemini_response_schema(schema)

    assert "additionalProperties" not in converted
    item_schema = converted["properties"]["candidates"]["items"]
    assert "additionalProperties" not in item_schema
    assert item_schema["properties"]["label"] == {"type": "string", "nullable": True}
    assert item_schema["properties"]["rationale"] == {
        "type": "string",
        "nullable": True,
    }


def test_generate_rejects_structured_text_that_does_not_match_schema() -> None:
    schema = {"type": "object", "required": ["answer"]}
    client = make_client(
        lambda request: httpx.Response(
            200,
            json=response_payload('{"different":"value"}'),
        )
    )

    with pytest.raises(GeminiInvalidResponseError):
        asyncio.run(
            client.generate(
                GeminiGenerateRequest(prompt="Solve", response_schema=schema)
            )
        )


def test_generate_rejects_invalid_response_schema_before_network_call() -> None:
    called = False

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal called
        called = True
        return httpx.Response(200, json=response_payload())

    with pytest.raises(GeminiInvalidRequestError):
        asyncio.run(
            make_client(handler).generate(
                GeminiGenerateRequest(
                    prompt="Solve",
                    response_schema={"type": "not-a-json-schema-type"},
                )
            )
        )

    assert called is False


def test_generate_retries_retryable_status_once() -> None:
    calls = 0

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        if calls == 1:
            return httpx.Response(503)
        return httpx.Response(200, json=response_payload())

    result = __import__("asyncio").run(
        make_client(handler).generate(GeminiGenerateRequest(prompt="hello"))
    )

    assert calls == 2
    assert result.text == "Gemini response"


def test_generate_stops_after_configured_retry_limit() -> None:
    calls = 0

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(503)

    with pytest.raises(GeminiUnavailableError):
        asyncio.run(
            make_client(handler).generate(GeminiGenerateRequest(prompt="hello"))
        )

    assert calls == 2


def test_generate_maps_timeout_rate_limit_and_network_errors_safely() -> None:
    timeout_calls = 0

    def timeout_handler(request: httpx.Request) -> httpx.Response:
        nonlocal timeout_calls
        timeout_calls += 1
        raise httpx.ReadTimeout("private timeout detail", request=request)

    with pytest.raises(GeminiTimeoutError) as timeout_error:
        asyncio.run(
            make_client(timeout_handler).generate(
                GeminiGenerateRequest(prompt="private prompt")
            )
        )

    assert timeout_calls == 2
    assert "private prompt" not in str(timeout_error.value)
    assert "private timeout detail" not in str(timeout_error.value)

    with pytest.raises(GeminiRateLimitError) as rate_error:
        asyncio.run(
            make_client(
                lambda request: httpx.Response(
                    429,
                    headers={"Retry-After": "3"},
                )
            ).generate(GeminiGenerateRequest(prompt="hello"))
        )
    assert rate_error.value.retry_after == 3.0

    network_calls = 0

    def network_error(request: httpx.Request) -> httpx.Response:
        nonlocal network_calls
        network_calls += 1
        raise httpx.ConnectError("network error", request=request)

    with pytest.raises(GeminiUnavailableError):
        asyncio.run(
            make_client(network_error).generate(GeminiGenerateRequest(prompt="hello"))
        )
    assert network_calls == 2


def test_generate_requires_api_key_and_rejects_malformed_upstream_data() -> None:
    no_key_client = make_client(
        lambda request: httpx.Response(200, json=response_payload()),
        settings=make_settings(gemini_api_key=None),
    )
    with pytest.raises(GeminiUnavailableError):
        asyncio.run(no_key_client.generate(GeminiGenerateRequest(prompt="hello")))

    invalid_responses = [
        httpx.Response(200, content=b"not json"),
        httpx.Response(200, json={"candidates": []}),
        httpx.Response(
            200,
            json={"candidates": [{"content": {"parts": []}}]},
        ),
    ]
    for upstream_response in invalid_responses:

        def handler(
            request: httpx.Request,
            response: httpx.Response = upstream_response,
        ) -> httpx.Response:
            return response

        with pytest.raises(GeminiInvalidResponseError):
            asyncio.run(
                make_client(handler).generate(GeminiGenerateRequest(prompt="hello"))
            )


@pytest.mark.parametrize(
    "values",
    [
        {"image_base64": "aGVsbG8="},
        {"image_mime_type": "image/jpeg"},
        {"image_base64": "not-base64", "image_mime_type": "image/jpeg"},
        {"image_base64": "aGVsbG8=", "image_mime_type": "image/gif"},
    ],
)
def test_generate_request_validates_image_pair_and_mime(
    values: dict[str, Any],
) -> None:
    with pytest.raises(ValidationError):
        GeminiGenerateRequest(prompt="hello", **values)


def test_generate_request_rejects_extra_fields_and_invalid_generation_options() -> None:
    with pytest.raises(ValidationError):
        GeminiGenerateRequest.model_validate({"prompt": "hello", "unsupported": True})
    with pytest.raises(ValidationError):
        GeminiGenerateRequest(prompt="hello", temperature=3)
    with pytest.raises(ValidationError):
        GeminiGenerateRequest(prompt="hello", max_output_tokens=0)
