from enum import Enum
from typing import Any

from pydantic import BaseModel, ConfigDict, Field, model_validator


class RecognitionDomain(str, Enum):
    TEXT = "text"
    PACKAGED_PRODUCT = "packaged_product"
    PREPARED_FOOD = "prepared_food"
    FLORA_FAUNA = "flora_fauna"
    EQUATION = "equation"


class ImageCrop(BaseModel):
    model_config = ConfigDict(extra="forbid")

    reference: str = Field(min_length=1)
    label: str | None = None
    bounding_box: list[float] | None = None


class ContextEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    scene_image_reference: str | None = Field(default=None, min_length=1)
    crops: list[ImageCrop] = Field(default_factory=list)
    text_context: str | None = None
    audio_context: str | None = None
    quality_score: float | None = Field(default=None, ge=0.0, le=1.0)
    metadata: dict[str, Any] = Field(default_factory=dict)


class PipelineInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    image_reference: str | None = Field(default=None, min_length=1)
    crops: list[ImageCrop] = Field(default_factory=list)
    context: ContextEnvelope = Field(default_factory=ContextEnvelope)

    @model_validator(mode="after")
    def require_image_or_crop(self) -> "PipelineInput":
        if not (
            self.image_reference
            or self.crops
            or self.context.scene_image_reference
            or self.context.crops
        ):
            raise ValueError(
                "pipeline input must include an image or at least one crop"
            )
        return self


class SourceAttribution(BaseModel):
    model_config = ConfigDict(extra="forbid")

    source_name: str = Field(min_length=1)
    source_type: str = Field(min_length=1)
    reference: str | None = None
    licence: str | None = None


class UnifiedResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    domain: RecognitionDomain | None = None
    entity: str | None = None
    label: str | None = None
    payload: dict[str, Any] = Field(default_factory=dict)
    confidence: float = Field(ge=0.0, le=1.0)
    data_source: SourceAttribution | None = None
    tier_used: str | None = None
    candidates: list[dict[str, Any]] = Field(default_factory=list)
    overlays: list[dict[str, Any]] = Field(default_factory=list)
    unresolved: bool = False
    uncertainty: float | None = Field(default=None, ge=0.0, le=1.0)
    warnings: list[str] = Field(default_factory=list)
    actions: list[dict[str, Any]] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_unresolved_state(self) -> "UnifiedResult":
        if self.unresolved:
            if self.domain is not None:
                raise ValueError("unresolved results must not specify a domain")
            return self
        if self.domain is None:
            raise ValueError("resolved results must specify a domain")
        if self.data_source is None:
            raise ValueError("resolved results must include a data source")
        return self


RecognitionResult = UnifiedResult


class RouterStrategy(str, Enum):
    """Supported domain-routing strategies (AI/ML §4.5; design.md §5.3)."""

    DETERMINISTIC_PREFILTER = "deterministic_prefilter"
    VISION_CLASSIFIER = "vision_classifier"
    MODEL_CASCADE = "model_cascade"
    MANUAL_OVERRIDE = "manual_override"


class RouterCandidate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    domain: RecognitionDomain
    confidence: float = Field(ge=0.0, le=1.0)
    label: str | None = None
    rationale: str | None = None


class RouterOutput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    strategy: RouterStrategy | None = None
    candidates: list[RouterCandidate] = Field(default_factory=list)
    selected_domains: list[RecognitionDomain] = Field(default_factory=list)
    threshold: float = Field(default=0.5, ge=0.0, le=1.0)
    unresolved: bool = False
    general_description_fallback: bool = True
    model_version: str | None = None
    latency_ms: float | None = Field(default=None, ge=0.0)

    @model_validator(mode="after")
    def apply_threshold_fallback(self) -> "RouterOutput":
        seen_domains: set[RecognitionDomain] = set()
        for candidate in self.candidates:
            if candidate.domain in seen_domains:
                raise ValueError(
                    f"duplicate domain in router candidates: {candidate.domain.value}"
                )
            seen_domains.add(candidate.domain)

        self.candidates.sort(
            key=lambda candidate: (-candidate.confidence, candidate.domain.value)
        )
        if not self.candidates or self.candidates[0].confidence < self.threshold:
            self.unresolved = True
        if self.unresolved:
            self.selected_domains = []
            return self

        passing = [
            candidate.domain
            for candidate in self.candidates
            if candidate.confidence >= self.threshold
        ]
        if not self.selected_domains:
            self.selected_domains = passing
            return self

        passing_set = set(passing)
        deduped: list[RecognitionDomain] = []
        for domain in self.selected_domains:
            if domain not in passing_set:
                raise ValueError(
                    f"selected domain {domain.value!r} is below threshold {self.threshold}"
                )
            if domain not in deduped:
                deduped.append(domain)
        self.selected_domains = deduped
        return self


class ConversationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    stored_result: UnifiedResult
    image_reference: str | None = None
    question: str = Field(min_length=1)
    context: ContextEnvelope = Field(default_factory=ContextEnvelope)


class ConversationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    answer: str = Field(min_length=1)
    grounded: bool
    confidence: float = Field(ge=0.0, le=1.0)
    uncertainty: float | None = Field(default=None, ge=0.0, le=1.0)
    sources: list[SourceAttribution] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)
