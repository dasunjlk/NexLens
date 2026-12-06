"""Pydantic v2 contracts for Supabase tables (profiles, consent, training contributions)."""

from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, model_validator

ConsentScope = Literal["training_contribution", "privacy_notice"]
TrainingDomain = Literal[
    "text", "packaged_product", "prepared_food", "flora_fauna", "equation"
]
AllowedImageMime = Literal["image/jpeg", "image/png", "image/webp"]

MAX_TRAINING_IMAGE_BYTES = 10 * 1024 * 1024


class UserProfileRecord(BaseModel):
    """Row contract for public.profiles."""

    id: UUID
    display_name: str = ""
    privacy_notice_version: str | None = None
    privacy_notice_accepted_at: datetime | None = None
    created_at: datetime
    updated_at: datetime


class ConsentRecord(BaseModel):
    """Row contract for public.consent_records (SRS FR-106..112)."""

    id: UUID
    user_id: UUID
    consent_scope: ConsentScope
    policy_version: str = Field(..., min_length=1)
    granted: bool
    granted_at: datetime
    revoked_at: datetime | None = None

    @model_validator(mode="after")
    def _validate_revocation_state(self) -> ConsentRecord:
        if self.granted and self.revoked_at is not None:
            raise ValueError("Active granted consent cannot have revoked_at set")
        if not self.granted and self.revoked_at is None:
            raise ValueError("Revoked consent must record revoked_at")
        return self


class TrainingContributionCreate(BaseModel):
    """Insert payload contract for public.training_contributions."""

    user_id: UUID
    consent_id: UUID
    domain: TrainingDomain
    storage_path: str = Field(..., min_length=1)
    sha256_digest: str = Field(..., pattern=r"^[a-f0-9]{64}$")
    mime_type: AllowedImageMime
    byte_size: int = Field(..., gt=0, le=MAX_TRAINING_IMAGE_BYTES)
    exif_stripped: Literal[True] = True
    pii_scrubbed: Literal[True] = True

    @model_validator(mode="after")
    def _validate_user_prefixed_path(self) -> TrainingContributionCreate:
        prefix = self.storage_path.split("/", 1)[0]
        if prefix != str(self.user_id):
            raise ValueError(
                "storage_path must be prefixed with '<user_id>/' for RLS isolation"
            )
        return self
