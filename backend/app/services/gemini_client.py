import asyncio
import json
from collections.abc import Callable
from typing import Any
from urllib.parse import quote

import httpx
from jsonschema import (  # type: ignore[import-untyped]
    Draft202012Validator,
    SchemaError,
    ValidationError,
)
from pydantic import ValidationError as PydanticValidationError

from app.config import ProxySettings, get_settings
from app.schemas.proxy import (
    GeminiGenerateRequest,
    GeminiGenerateResponse,
    GeminiUsage,
    ProxyErrorCode,
)


class GeminiClientError(Exception):
    status_code = 502
    error_code = ProxyErrorCode.INVALID_UPSTREAM_RESPONSE
    safe_message = "Gemini returned an invalid response"
    retry_after: float | None = None


class GeminiRateLimitError(GeminiClientError):
    status_code = 429
    error_code = ProxyErrorCode.RATE_LIMITED
    safe_message = "Gemini request limit reached"

    def __init__(self, retry_after: float | None = None) -> None:
        super().__init__(self.safe_message)
        self.retry_after = retry_after


class GeminiInvalidRequestError(GeminiClientError):
    status_code = 400
    error_code = ProxyErrorCode.INVALID_REQUEST
    safe_message = "Gemini request schema is invalid"


class GeminiTimeoutError(GeminiClientError):
    status_code = 504
    error_code = ProxyErrorCode.UPSTREAM_TIMEOUT
    safe_message = "Gemini request timed out"


class GeminiUnavailableError(GeminiClientError):
    status_code = 503
    error_code = ProxyErrorCode.UPSTREAM_UNAVAILABLE
    safe_message = "Gemini service is unavailable"


class GeminiInvalidResponseError(GeminiClientError):
    status_code = 502
    error_code = ProxyErrorCode.INVALID_UPSTREAM_RESPONSE
    safe_message = "Gemini returned an invalid response"


def to_gemini_response_schema(schema: dict[str, Any]) -> dict[str, Any]:
    """Convert a Draft-2020-12 JSON Schema dict to Gemini's OpenAPI 3.0 subset."""
    converted: dict[str, Any] = {}
    for key, value in schema.items():
        if key == "additionalProperties":
            continue
        if key == "type" and isinstance(value, list):
            non_null = [item for item in value if item != "null"]
            if len(non_null) == 1:
                converted["type"] = non_null[0]
            else:
                converted["type"] = non_null[0] if non_null else "string"
            if "null" in value:
                converted["nullable"] = True
            continue
        if key == "properties" and isinstance(value, dict):
            converted["properties"] = {
                prop_name: (
                    to_gemini_response_schema(prop_schema)
                    if isinstance(prop_schema, dict)
                    else prop_schema
                )
                for prop_name, prop_schema in value.items()
            }
            continue
        if key == "items" and isinstance(value, dict):
            converted["items"] = to_gemini_response_schema(value)
            continue
        converted[key] = value
    return converted


class GeminiClient:
    def __init__(
        self,
        settings: ProxySettings | None = None,
        transport_factory: Callable[[], httpx.AsyncBaseTransport] | None = None,
    ) -> None:
        self._settings = settings or get_settings()
        self._transport_factory = transport_factory

    async def generate(
        self,
        request: GeminiGenerateRequest,
    ) -> GeminiGenerateResponse:
        if request.response_schema is not None:
            try:
                Draft202012Validator.check_schema(request.response_schema)
            except SchemaError:
                raise GeminiInvalidRequestError() from None

        api_key = self._settings.gemini_api_key
        if api_key is None:
            raise GeminiUnavailableError()

        url = (
            f"{str(self._settings.gemini_base_url).rstrip('/')}/models/"
            f"{quote(self._settings.gemini_model, safe='')}:generateContent"
        )
        headers = {"x-goog-api-key": api_key.get_secret_value()}
        payload = self._build_payload(request)
        retries = self._settings.gemini_max_retries

        async with httpx.AsyncClient(
            timeout=self._settings.gemini_timeout_seconds,
            transport=(
                self._transport_factory()
                if self._transport_factory is not None
                else None
            ),
        ) as client:
            for attempt in range(retries + 1):
                try:
                    response = await client.post(url, headers=headers, json=payload)
                except httpx.TimeoutException:
                    if attempt < retries:
                        await self._wait_before_retry(attempt)
                        continue
                    raise GeminiTimeoutError() from None
                except httpx.RequestError:
                    if attempt < retries:
                        await self._wait_before_retry(attempt)
                        continue
                    raise GeminiUnavailableError() from None

                status_code = response.status_code
                if status_code in (408, 429) or 500 <= status_code < 600:
                    if attempt < retries:
                        await self._wait_before_retry(attempt)
                        continue
                    if status_code == 408:
                        raise GeminiTimeoutError()
                    if status_code == 429:
                        raise GeminiRateLimitError(
                            self._retry_after(response.headers.get("Retry-After"))
                        )
                    raise GeminiUnavailableError()
                if not response.is_success:
                    raise GeminiInvalidResponseError()
                return self._parse_response(response, request)

        raise GeminiUnavailableError()

    @staticmethod
    def _build_payload(request: GeminiGenerateRequest) -> dict[str, Any]:
        parts: list[dict[str, Any]] = [{"text": request.prompt}]
        if request.image_base64 is not None and request.image_mime_type is not None:
            parts.append(
                {
                    "inline_data": {
                        "mime_type": request.image_mime_type,
                        "data": request.image_base64,
                    }
                }
            )

        payload: dict[str, Any] = {
            "contents": [{"role": "user", "parts": parts}],
        }
        if request.system_instruction is not None:
            payload["systemInstruction"] = {
                "parts": [{"text": request.system_instruction}]
            }

        generation_config: dict[str, Any] = {}
        if request.temperature is not None:
            generation_config["temperature"] = request.temperature
        if request.max_output_tokens is not None:
            generation_config["maxOutputTokens"] = request.max_output_tokens
        if request.response_schema is not None:
            generation_config["responseMimeType"] = "application/json"
            generation_config["responseSchema"] = to_gemini_response_schema(
                request.response_schema
            )
        if generation_config:
            payload["generationConfig"] = generation_config
        return payload

    def _parse_response(
        self,
        response: httpx.Response,
        request: GeminiGenerateRequest,
    ) -> GeminiGenerateResponse:
        try:
            body: Any = response.json()
        except ValueError:
            raise GeminiInvalidResponseError() from None

        if not isinstance(body, dict):
            raise GeminiInvalidResponseError()
        candidates = body.get("candidates")
        if not isinstance(candidates, list) or not candidates:
            raise GeminiInvalidResponseError()
        candidate = candidates[0]
        if not isinstance(candidate, dict):
            raise GeminiInvalidResponseError()
        content = candidate.get("content")
        if not isinstance(content, dict):
            raise GeminiInvalidResponseError()
        response_parts = content.get("parts")
        if not isinstance(response_parts, list):
            raise GeminiInvalidResponseError()

        text_parts = [
            part["text"]
            for part in response_parts
            if isinstance(part, dict) and isinstance(part.get("text"), str)
        ]
        text = "".join(text_parts)
        if not text:
            raise GeminiInvalidResponseError()

        parsed_json: Any | None = None
        if request.response_schema is not None:
            try:
                parsed_json = json.loads(text)
                Draft202012Validator.check_schema(request.response_schema)
                Draft202012Validator(request.response_schema).validate(parsed_json)
            except (json.JSONDecodeError, SchemaError, ValidationError):
                raise GeminiInvalidResponseError() from None

        usage_metadata = body.get("usageMetadata")
        usage = GeminiUsage()
        if isinstance(usage_metadata, dict):
            try:
                usage = GeminiUsage(
                    prompt_tokens=usage_metadata.get("promptTokenCount"),
                    completion_tokens=usage_metadata.get("candidatesTokenCount"),
                    total_tokens=usage_metadata.get("totalTokenCount"),
                )
            except PydanticValidationError:
                raise GeminiInvalidResponseError() from None

        finish_reason = candidate.get("finishReason", "UNKNOWN")
        if not isinstance(finish_reason, str) or not finish_reason:
            finish_reason = "UNKNOWN"
        model = body.get("modelVersion", self._settings.gemini_model)
        if not isinstance(model, str) or not model:
            model = self._settings.gemini_model

        return GeminiGenerateResponse(
            text=text,
            parsed_json=parsed_json,
            model=model,
            finish_reason=finish_reason,
            usage=usage,
        )

    @staticmethod
    async def _wait_before_retry(attempt: int) -> None:
        await asyncio.sleep(min(0.1 * (attempt + 1), 1.0))

    @staticmethod
    def _retry_after(value: str | None) -> float | None:
        if value is None:
            return None
        try:
            return max(0.0, float(value))
        except ValueError:
            return None
