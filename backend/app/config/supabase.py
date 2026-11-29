"""Supabase environment configuration loader for NexLens (T015)."""

from __future__ import annotations

import os
from collections.abc import Mapping

from pydantic import BaseModel, Field, field_validator


class SupabaseSettings(BaseModel):
    """Validated Supabase configuration loaded from environment variables."""

    url: str = Field(..., min_length=1)
    anon_key: str = Field(..., min_length=1)
    service_role_key: str | None = None
    training_bucket: str = Field(default="training-images", min_length=1)
    jwt_audience: str = Field(default="authenticated", min_length=1)

    @field_validator("url")
    @classmethod
    def _validate_url(cls, value: str) -> str:
        cleaned = value.strip().rstrip("/")
        if not cleaned.startswith(("https://", "http://localhost", "http://127.0.0.1")):
            raise ValueError(
                "SUPABASE_URL must use https:// (or localhost for local CLI)"
            )
        return cleaned

    @field_validator("anon_key", "training_bucket", "jwt_audience")
    @classmethod
    def _strip_required(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Configuration value must not be blank")
        return cleaned

    @property
    def rest_url(self) -> str:
        return f"{self.url}/rest/v1"

    @property
    def auth_url(self) -> str:
        return f"{self.url}/auth/v1"

    @property
    def storage_url(self) -> str:
        return f"{self.url}/storage/v1"


def load_supabase_settings(
    env: Mapping[str, str] | None = None,
) -> SupabaseSettings | None:
    """Return validated SupabaseSettings when configured, else None."""
    source = env if env is not None else os.environ
    url = source.get("SUPABASE_URL", "").strip()
    anon_key = source.get("SUPABASE_ANON_KEY", "").strip()
    if not url or not anon_key:
        return None
    service_role = source.get("SUPABASE_SERVICE_ROLE_KEY", "").strip() or None
    bucket = (
        source.get("SUPABASE_TRAINING_BUCKET", "training-images").strip()
        or "training-images"
    )
    return SupabaseSettings(
        url=url,
        anon_key=anon_key,
        service_role_key=service_role,
        training_bucket=bucket,
    )
