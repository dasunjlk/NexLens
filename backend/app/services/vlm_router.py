"""Vision-model classifier router strategy (AI/ML §4.5; T023)."""

import asyncio
import math
from concurrent.futures import ThreadPoolExecutor
from time import perf_counter
from typing import Any

from pydantic import BaseModel, ConfigDict, Field

from app.config.settings import ProxySettings, get_settings
from app.schemas.contracts import (
    PipelineInput,
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    RouterStrategy,
)
from app.services.gemini_client import (
    GeminiClient,
    GeminiClientError,
    GeminiInvalidResponseError,
)
from app.services.router import (
    BaseRouterStrategy,
    RouterStrategyMetadata,
    RouterStrategyRegistry,
)

_PROB_EPSILON = 1e-6

_SYSTEM_INSTRUCTION = (
    "You are the NexLens domain classifier. Classify the input into one or more "
    "of the five supported domains: text, packaged_product, prepared_food, "
    "flora_fauna, equation. Return ranked candidates with calibrated confidence "
    "scores in [0.0, 1.0]. Never invent a sixth domain."
)

VLM_CLASSIFICATION_SCHEMA: dict[str, Any] = {
    "type": "object",
    "additionalProperties": False,
    "required": ["candidates"],
    "properties": {
        "candidates": {
            "type": "array",
            "items": {
                "type": "object",
                "additionalProperties": False,
                "required": ["domain", "confidence"],
                "properties": {
                    "domain": {
                        "type": "string",
                        "enum": [domain.value for domain in RecognitionDomain],
                    },
                    "confidence": {
                        "type": "number",
                        "minimum": 0.0,
                        "maximum": 1.0,
                    },
                    "label": {"type": ["string", "null"]},
                    "rationale": {"type": ["string", "null"]},
                },
            },
        }
    },
}


class VlmRouterConfig(BaseModel):
    """Externalized configuration for VisionClassifierStrategy."""

    model_config = ConfigDict(extra="forbid")

    threshold: float = Field(default=0.5, ge=0.0, le=1.0)
    temperature: float = Field(default=0.1, ge=0.0, le=2.0)
    max_output_tokens: int = Field(default=512, ge=1)
    calibration_temperature: float = Field(default=1.0, gt=0.0)
    model_version: str = Field(default="vlm-gemini-v1", min_length=1)
    fail_soft_on_error: bool = True

    @classmethod
    def from_settings(cls, settings: ProxySettings | None = None) -> "VlmRouterConfig":
        """Build VlmRouterConfig from ProxySettings (env-backed)."""
        cfg = settings or get_settings()
        return cls(
            threshold=cfg.vlm_router_threshold,
            temperature=cfg.vlm_router_temperature,
            max_output_tokens=cfg.vlm_router_max_output_tokens,
            calibration_temperature=cfg.vlm_router_calibration_temperature,
            model_version=cfg.vlm_router_model_version,
        )


def calibrate_confidence(
    raw_confidence: float,
    calibration_temperature: float,
) -> float:
    """Apply temperature scaling to a probability in [0.0, 1.0] (AI/ML §4.5)."""
    clamped = min(max(float(raw_confidence), 0.0), 1.0)
    if calibration_temperature == 1.0:
        return clamped
    bounded = min(max(clamped, _PROB_EPSILON), 1.0 - _PROB_EPSILON)
    logit = math.log(bounded / (1.0 - bounded))
    scaled_logit = logit / calibration_temperature
    return 1.0 / (1.0 + math.exp(-scaled_logit))


class VisionClassifierStrategy(BaseRouterStrategy):
    """Vision-language domain classifier backed by GeminiClient (T016, T023)."""

    def __init__(
        self,
        gemini_client: GeminiClient | None = None,
        config: VlmRouterConfig | None = None,
    ) -> None:
        self._config = config or VlmRouterConfig.from_settings()
        self._gemini_client = gemini_client or GeminiClient()
        self.last_degraded_reason: str | None = None
        self._metadata = RouterStrategyMetadata(
            strategy_id="vision_classifier",
            strategy_type=RouterStrategy.VISION_CLASSIFIER,
            version=self._config.model_version,
            description="Gemini vision-language domain classifier with structured output",
        )

    @property
    def metadata(self) -> RouterStrategyMetadata:
        return self._metadata

    async def route_async(
        self,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        """Classify pipeline_input asynchronously via GeminiClient."""
        start = perf_counter()
        effective_threshold = self._config.threshold if threshold is None else threshold
        self.last_degraded_reason = None
        try:
            request = self._build_request(pipeline_input)
            response = await self._gemini_client.generate(request)
            candidates = self._parse_candidates(response.parsed_json)
        except GeminiClientError:
            if not self._config.fail_soft_on_error:
                raise
            self.last_degraded_reason = "vlm_upstream_unavailable"
            candidates = []
        except (ValueError, TypeError, KeyError):
            if not self._config.fail_soft_on_error:
                raise
            self.last_degraded_reason = "vlm_invalid_response"
            candidates = []

        latency_ms = round((perf_counter() - start) * 1000.0, 4)
        return RouterOutput(
            strategy=RouterStrategy.VISION_CLASSIFIER,
            candidates=candidates,
            threshold=effective_threshold,
            model_version=self._config.model_version,
            latency_ms=latency_ms,
        )

    def route(
        self,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        """Synchronous BaseRouterStrategy entrypoint bridging to route_async."""
        try:
            asyncio.get_running_loop()
        except RuntimeError:
            return asyncio.run(self.route_async(pipeline_input, threshold=threshold))

        with ThreadPoolExecutor(max_workers=1) as executor:
            future = executor.submit(
                asyncio.run,
                self.route_async(pipeline_input, threshold=threshold),
            )
            return future.result()

    def _build_request(self, pipeline_input: PipelineInput) -> Any:
        from app.schemas.proxy import GeminiGenerateRequest

        metadata = pipeline_input.context.metadata
        image_base64 = metadata.get("image_base64")
        image_mime_type = metadata.get("image_mime_type")

        prompt_parts = [
            "Classify the captured subject into the NexLens recognition domains."
        ]
        if pipeline_input.context.text_context:
            prompt_parts.append(f"Context: {pipeline_input.context.text_context}")

        return GeminiGenerateRequest(
            prompt="\n".join(prompt_parts),
            system_instruction=_SYSTEM_INSTRUCTION,
            image_base64=image_base64 if isinstance(image_base64, str) else None,
            image_mime_type=(
                image_mime_type
                if image_mime_type in ("image/jpeg", "image/png", "image/webp")
                else None
            ),
            response_schema=VLM_CLASSIFICATION_SCHEMA,
            temperature=self._config.temperature,
            max_output_tokens=self._config.max_output_tokens,
        )

    def _parse_candidates(self, parsed_json: Any) -> list[RouterCandidate]:
        if not isinstance(parsed_json, dict):
            raise GeminiInvalidResponseError()
        raw_candidates = parsed_json.get("candidates")
        if not isinstance(raw_candidates, list):
            raise GeminiInvalidResponseError()

        by_domain: dict[RecognitionDomain, RouterCandidate] = {}
        for item in raw_candidates:
            if not isinstance(item, dict):
                raise GeminiInvalidResponseError()
            domain = RecognitionDomain(item["domain"])
            confidence = calibrate_confidence(
                float(item["confidence"]),
                self._config.calibration_temperature,
            )
            label = item.get("label")
            rationale = item.get("rationale")
            candidate = RouterCandidate(
                domain=domain,
                confidence=confidence,
                label=str(label) if label is not None else None,
                rationale=str(rationale) if rationale is not None else None,
            )
            existing = by_domain.get(domain)
            if existing is None or candidate.confidence > existing.confidence:
                by_domain[domain] = candidate

        return list(by_domain.values())


def register_vlm_strategy(
    registry: RouterStrategyRegistry,
    gemini_client: GeminiClient | None = None,
    config: VlmRouterConfig | None = None,
) -> VisionClassifierStrategy:
    """Instantiate and register VisionClassifierStrategy in registry."""
    strategy = VisionClassifierStrategy(gemini_client=gemini_client, config=config)
    registry.register(strategy)
    return strategy
