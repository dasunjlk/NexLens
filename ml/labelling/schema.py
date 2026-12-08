"""Canonical label schema and dataset manifest models (SRS DR-12; AI/ML §6.3)."""

from datetime import UTC, datetime
from enum import Enum
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator


class DomainLabel(str, Enum):
    """Canonical recognition domains aligned with backend RecognitionDomain."""

    TEXT = "text"
    PACKAGED_PRODUCT = "packaged_product"
    PREPARED_FOOD = "prepared_food"
    FLORA_FAUNA = "flora_fauna"
    EQUATION = "equation"


class ImageSourceType(str, Enum):
    """Permitted dataset image provenance categories (SRS DR-12; C-20)."""

    TEAM_CAPTURE = "team_capture"
    PUBLIC_DATASET = "public_dataset"
    CONSENTED_USER = "consented_user"


def _normalize_domains(domains: list[DomainLabel]) -> list[DomainLabel]:
    """Deduplicate and sort domain labels deterministically by value."""
    return sorted(set(domains), key=lambda domain: domain.value)


def _validate_flag_domain_consistency(
    domains: list[DomainLabel],
    is_labelable: bool,
    is_general_fallback: bool,
    context: str,
) -> None:
    """Enforce protocol rules between flags and assigned domain labels."""
    if is_general_fallback and not is_labelable:
        raise ValueError(
            f"{context}: unlabelable items cannot also be marked general fallback"
        )
    if not is_labelable and domains:
        raise ValueError(f"{context}: unlabelable items must not specify domains")
    if is_general_fallback and domains:
        raise ValueError(f"{context}: general fallback items must not specify domains")


class AnnotatorSubmission(BaseModel):
    """Single annotator's multi-label submission for an image."""

    model_config = ConfigDict(extra="forbid")

    annotator_id: str = Field(min_length=1)
    domains: list[DomainLabel] = Field(default_factory=list)
    is_labelable: bool = True
    is_handwritten_negative: bool = False
    is_general_fallback: bool = False
    notes: str | None = None
    annotated_at: datetime | None = None

    @model_validator(mode="after")
    def validate_submission(self) -> "AnnotatorSubmission":
        """Normalize domains and enforce protocol flag invariants."""
        self.domains = _normalize_domains(self.domains)
        _validate_flag_domain_consistency(
            domains=self.domains,
            is_labelable=self.is_labelable,
            is_general_fallback=self.is_general_fallback,
            context="AnnotatorSubmission",
        )
        return self


class DatasetRecord(BaseModel):
    """Canonical labelled dataset record (SRS DR-12)."""

    model_config = ConfigDict(extra="forbid")

    image_id: str = Field(min_length=1)
    image_path: str = Field(min_length=1)
    image_source: ImageSourceType
    source_detail: str = Field(min_length=1)
    licence: str = Field(min_length=1)
    consent_verified: bool
    annotator_1: AnnotatorSubmission
    annotator_2: AnnotatorSubmission | None = None
    ground_truth_domains: list[DomainLabel] = Field(default_factory=list)
    is_labelable: bool = True
    is_handwritten_negative: bool = False
    is_general_fallback: bool = False
    adjudication_notes: str | None = None

    @model_validator(mode="after")
    def validate_record(self) -> "DatasetRecord":
        """Normalize ground-truth domains and enforce annotator/flag invariants."""
        self.ground_truth_domains = _normalize_domains(self.ground_truth_domains)
        _validate_flag_domain_consistency(
            domains=self.ground_truth_domains,
            is_labelable=self.is_labelable,
            is_general_fallback=self.is_general_fallback,
            context="DatasetRecord",
        )
        if (
            self.annotator_2 is not None
            and self.annotator_1.annotator_id == self.annotator_2.annotator_id
        ):
            raise ValueError(
                "annotator_1 and annotator_2 must have distinct annotator_id values"
            )
        return self


class DatasetManifest(BaseModel):
    """Versioned collection of labelled dataset records for a split."""

    model_config = ConfigDict(extra="forbid")

    schema_version: str = Field(default="1.0.0", min_length=1)
    split: Literal["train", "val", "eval"]
    created_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
    records: list[DatasetRecord] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_unique_image_ids(self) -> "DatasetManifest":
        """Ensure every record in a manifest has a unique image_id."""
        seen: set[str] = set()
        for record in self.records:
            if record.image_id in seen:
                raise ValueError(f"Duplicate image_id in manifest: {record.image_id}")
            seen.add(record.image_id)
        return self
