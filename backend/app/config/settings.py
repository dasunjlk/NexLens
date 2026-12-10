from functools import lru_cache

from pydantic import AnyHttpUrl, Field, SecretStr, TypeAdapter, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class ProxySettings(BaseSettings):
    model_config = SettingsConfigDict(
        case_sensitive=False,
        extra="ignore",
        validate_default=True,
    )

    gemini_api_key: SecretStr | None = None
    gemini_model: str = "gemini-2.5-flash"
    gemini_base_url: str = "https://generativelanguage.googleapis.com/v1beta"
    gemini_timeout_seconds: float = Field(default=15.0, gt=0)
    gemini_max_retries: int = Field(default=1, ge=0)
    plantnet_api_key: SecretStr | None = None
    supabase_url: str | None = None
    supabase_anon_key: SecretStr | None = None
    supabase_auth_timeout_seconds: float = Field(default=10.0, gt=0)
    rate_limit_requests_per_minute: int = Field(default=30, gt=0)
    environment: str = "development"
    vlm_router_threshold: float = Field(default=0.5, ge=0.0, le=1.0)
    vlm_router_temperature: float = Field(default=0.1, ge=0.0, le=2.0)
    vlm_router_max_output_tokens: int = Field(default=512, ge=1)
    vlm_router_calibration_temperature: float = Field(default=1.0, gt=0.0)
    vlm_router_model_version: str = Field(default="vlm-gemini-v1", min_length=1)

    @field_validator("gemini_base_url", "supabase_url")
    @classmethod
    def validate_service_url(cls, value: str | None) -> str | None:
        if value is not None:
            parsed_url = TypeAdapter(AnyHttpUrl).validate_python(value)
            if parsed_url.scheme != "https":
                raise ValueError("service URLs must use HTTPS")
        return value


@lru_cache(maxsize=1)
def get_settings() -> ProxySettings:
    return ProxySettings()
