import base64
import binascii
from enum import Enum
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.config import get_settings
from app.schemas.contracts import (
    PipelineInput,
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    UnifiedResult,
)


class ProxyErrorCode(str, Enum):
    INVALID_REQUEST = "invalid_request"
    UNAUTHORIZED = "unauthorized"
    RATE_LIMITED = "rate_limited"
    UPSTREAM_TIMEOUT = "upstream_timeout"
    UPSTREAM_UNAVAILABLE = "upstream_unavailable"
    INVALID_UPSTREAM_RESPONSE = "invalid_upstream_response"


class ProxyErrorResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    code: ProxyErrorCode
    message: str = Field(min_length=1)
    request_id: str = Field(min_length=1)


class HealthResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    status: Literal["ok"] = "ok"


class GeminiGenerateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    prompt: str = Field(min_length=1)
    system_instruction: str | None = Field(default=None, min_length=1)
    image_base64: str | None = Field(default=None, min_length=1)
    image_mime_type: Literal["image/jpeg", "image/png", "image/webp"] | None = None
    response_schema: dict[str, Any] | None = None
    temperature: float | None = Field(default=None, ge=0.0, le=2.0)
    max_output_tokens: int | None = Field(default=None, ge=1)

    @field_validator("image_base64")
    @classmethod
    def validate_image_base64(cls, value: str | None) -> str | None:
        if value is None:
            return None
        max_len = get_settings().max_image_base64_length
        if len(value) > max_len:
            raise ValueError(
                f"image_base64 exceeds maximum allowed length of {max_len} characters"
            )
        try:
            base64.b64decode(value, validate=True)
        except (binascii.Error, ValueError) as exc:
            raise ValueError("image_base64 must contain valid base64 data") from exc
        return value

    @model_validator(mode="after")
    def require_paired_image_fields(self) -> "GeminiGenerateRequest":
        if (self.image_base64 is None) != (self.image_mime_type is None):
            raise ValueError(
                "image_base64 and image_mime_type must be provided together"
            )
        return self


class GeminiUsage(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    prompt_tokens: int | None = Field(default=None, ge=0)
    completion_tokens: int | None = Field(default=None, ge=0)
    total_tokens: int | None = Field(default=None, ge=0)


class GeminiGenerateResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    text: str
    parsed_json: Any | None = None
    model: str = Field(min_length=1)
    finish_reason: str = Field(min_length=1)
    usage: GeminiUsage = Field(default_factory=GeminiUsage)


from app.services.uncertainty_policy import RoutingAction


class RecognizeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    input: PipelineInput
    strategy_id: str | None = Field(default=None, min_length=1)
    threshold: float | None = Field(default=None, ge=0.0, le=1.0)
    override_domain: RecognitionDomain | None = None

    @model_validator(mode="after")
    def validate_metadata_image_size(self) -> "RecognizeRequest":
        raw_image_b64 = self.input.context.metadata.get("image_base64")
        if isinstance(raw_image_b64, str):
            max_len = get_settings().max_image_base64_length
            if len(raw_image_b64) > max_len:
                raise ValueError(
                    f"image_base64 exceeds maximum allowed length of {max_len} characters"
                )
        return self


class RecognizeResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    action: RoutingAction
    router_output: RouterOutput
    prompt_candidates: list[RouterCandidate] = Field(default_factory=list)
    general_description_fallback: bool = True
    decision_reason: str | None = None
    results: dict[str, UnifiedResult] = Field(default_factory=dict)
    errors: dict[str, str] = Field(default_factory=dict)
    router_warnings: list[str] = Field(default_factory=list)
    degraded_reason: str | None = None
