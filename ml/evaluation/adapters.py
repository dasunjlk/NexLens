"""EvalStrategy adapters bridging NexLens routers to the evaluation harness (T036)."""

from __future__ import annotations

import base64
import math
from pathlib import Path
from time import perf_counter
from typing import Any, Protocol

from pydantic import BaseModel, ConfigDict, Field

from evaluation.schemas import (
    PredictionRecord,
    PredictionSet,
    ScoredCandidate,
    StrategyName,
)
from evaluation.strategy import EvalStrategy
from labelling.schema import DatasetRecord, DomainLabel

_PROB_EPSILON = 1e-6
_STRONG_MATH_OPERATORS = frozenset("=+×÷√∫∑∏≈≠≤≥±^")
_ALL_MATH_CHARS = _STRONG_MATH_OPERATORS | frozenset("-*/()")
_MIME_BY_SUFFIX: dict[str, str] = {
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".png": "image/png",
    ".webp": "image/webp",
}


class EvalPricingConfig(BaseModel):
    """Configurable per-1M-token USD pricing for cloud VLM cost estimation."""

    model_config = ConfigDict(extra="forbid")

    input_cost_per_1m_usd: float = Field(default=0.10, ge=0.0)
    output_cost_per_1m_usd: float = Field(default=0.40, ge=0.0)

    def estimate_cost_usd(
        self,
        prompt_tokens: int | None,
        completion_tokens: int | None,
    ) -> float:
        """Estimate request cost in USD from token counts."""
        in_tokens = max(0, prompt_tokens or 0)
        out_tokens = max(0, completion_tokens or 0)
        cost = (in_tokens / 1_000_000.0) * self.input_cost_per_1m_usd + (
            out_tokens / 1_000_000.0
        ) * self.output_cost_per_1m_usd
        return round(cost, 8)


class PrefilterEvalConfig(BaseModel):
    """Configurable thresholds mirroring T022 DeterministicPrefilterStrategy."""

    model_config = ConfigDict(extra="forbid")

    threshold: float = Field(default=0.5, ge=0.0, le=1.0)
    valid_barcode_confidence: float = Field(default=0.95, ge=0.0, le=1.0)
    invalid_barcode_confidence: float = Field(default=0.35, ge=0.0, le=1.0)
    ocr_text_confidence: float = Field(default=0.85, ge=0.0, le=1.0)
    math_symbol_confidence: float = Field(default=0.70, ge=0.0, le=1.0)
    min_text_chars: int = Field(default=12, ge=1)
    min_text_blocks: int = Field(default=1, ge=1)
    min_math_chars: int = Field(default=3, ge=1)
    math_symbol_ratio_threshold: float = Field(default=0.15, ge=0.0, le=1.0)
    model_version: str = Field(default="prefilter-v1", min_length=1)


class VlmEvalConfig(BaseModel):
    """Configurable thresholds and calibration for T023 VisionClassifierStrategy."""

    model_config = ConfigDict(extra="forbid")

    threshold: float = Field(default=0.5, ge=0.0, le=1.0)
    calibration_temperature: float = Field(default=1.0, gt=0.0)
    model_version: str = Field(default="vlm-gemini-v1", min_length=1)
    pricing: EvalPricingConfig = Field(default_factory=EvalPricingConfig)


class VlmRawResult(BaseModel):
    """Normalized response returned by a VLM classifier callable."""

    model_config = ConfigDict(extra="forbid")

    candidates: list[ScoredCandidate] = Field(default_factory=list)
    prompt_tokens: int | None = Field(default=None, ge=0)
    completion_tokens: int | None = Field(default=None, ge=0)
    latency_ms: float | None = Field(default=None, ge=0.0)


class VlmClassifyFn(Protocol):
    """Callable protocol for classifying an image into VlmRawResult."""

    def __call__(self, image_base64: str, image_mime_type: str) -> VlmRawResult:
        """Classify a base64-encoded image and return raw candidates + usage."""
        ...


def calibrate_confidence(raw_confidence: float, temperature: float) -> float:
    """Apply logit temperature scaling to a probability in [0.0, 1.0]."""
    clamped = min(max(float(raw_confidence), 0.0), 1.0)
    if temperature == 1.0:
        return clamped
    bounded = min(max(clamped, _PROB_EPSILON), 1.0 - _PROB_EPSILON)
    logit = math.log(bounded / (1.0 - bounded))
    return 1.0 / (1.0 + math.exp(-(logit / temperature)))


def _is_math_heavy(text: str, config: PrefilterEvalConfig) -> bool:
    non_ws = "".join(text.split())
    if len(non_ws) < config.min_math_chars:
        return False
    if not any(ch in _STRONG_MATH_OPERATORS for ch in non_ws):
        return False
    math_count = sum(1 for ch in non_ws if ch in _ALL_MATH_CHARS)
    return (math_count / len(non_ws)) >= config.math_symbol_ratio_threshold


def score_prefilter_signals(
    *,
    barcodes: list[dict[str, Any]],
    ocr_text: str,
    ocr_blocks: list[str],
    config: PrefilterEvalConfig,
) -> list[ScoredCandidate]:
    """Deterministically score pre-extracted barcode and OCR signals (T022 parity)."""
    candidates: list[ScoredCandidate] = []

    if any(bool(b.get("is_valid")) for b in barcodes):
        candidates.append(
            ScoredCandidate(
                domain=DomainLabel.PACKAGED_PRODUCT,
                confidence=config.valid_barcode_confidence,
            )
        )
    elif barcodes:
        candidates.append(
            ScoredCandidate(
                domain=DomainLabel.PACKAGED_PRODUCT,
                confidence=config.invalid_barcode_confidence,
            )
        )

    trimmed = ocr_text.strip()
    if trimmed:
        has_sufficient_text = (
            len(trimmed) >= config.min_text_chars
            or len(ocr_blocks) >= config.min_text_blocks
        )
        if _is_math_heavy(trimmed, config):
            candidates.append(
                ScoredCandidate(
                    domain=DomainLabel.EQUATION,
                    confidence=config.math_symbol_confidence,
                )
            )
            if len(trimmed) >= config.min_text_chars * 2:
                candidates.append(
                    ScoredCandidate(
                        domain=DomainLabel.TEXT,
                        confidence=config.ocr_text_confidence,
                    )
                )
        elif has_sufficient_text:
            candidates.append(
                ScoredCandidate(
                    domain=DomainLabel.TEXT,
                    confidence=config.ocr_text_confidence,
                )
            )

    return candidates


def build_prediction_record(
    *,
    image_id: str,
    candidates: list[ScoredCandidate],
    threshold: float,
    latency_ms: float,
    cost_usd: float = 0.0,
) -> PredictionRecord:
    """Apply threshold policy to ranked candidates and return PredictionRecord."""
    deduped: dict[DomainLabel, ScoredCandidate] = {}
    for cand in candidates:
        existing = deduped.get(cand.domain)
        if existing is None or cand.confidence > existing.confidence:
            deduped[cand.domain] = cand

    sorted_candidates = sorted(
        deduped.values(), key=lambda c: (-c.confidence, c.domain.value)
    )
    passing = [c.domain for c in sorted_candidates if c.confidence >= threshold]
    if not passing:
        return PredictionRecord(
            image_id=image_id,
            candidates=sorted_candidates,
            predicted_domains=[],
            unresolved=True,
            latency_ms=latency_ms,
            cost_usd=cost_usd,
        )
    return PredictionRecord(
        image_id=image_id,
        candidates=sorted_candidates,
        predicted_domains=passing,
        unresolved=False,
        latency_ms=latency_ms,
        cost_usd=cost_usd,
    )


class PrefilterSignalEvalStrategy(EvalStrategy):
    """EvalStrategy evaluating T022 deterministic pre-filter over perception signals."""

    def __init__(
        self,
        signals_by_image_id: dict[str, dict[str, Any]],
        config: PrefilterEvalConfig | None = None,
    ) -> None:
        self._signals = signals_by_image_id
        self._config = config or PrefilterEvalConfig()

    @property
    def strategy_name(self) -> StrategyName:
        return StrategyName.DETERMINISTIC_PREFILTER

    @property
    def model_version(self) -> str:
        return self._config.model_version

    def predict(self, record: DatasetRecord) -> PredictionRecord:
        start = perf_counter()
        signal = self._signals.get(record.image_id, {})
        raw_barcodes = signal.get("barcodes")
        barcodes = (
            [b for b in raw_barcodes if isinstance(b, dict)]
            if isinstance(raw_barcodes, list)
            else []
        )
        raw_ocr = signal.get("ocr")
        ocr_text = ""
        ocr_blocks: list[str] = []
        if isinstance(raw_ocr, dict):
            ocr_text = str(raw_ocr.get("text") or "")
            raw_blocks = raw_ocr.get("blocks")
            if isinstance(raw_blocks, list):
                ocr_blocks = [str(b) for b in raw_blocks if str(b).strip()]

        candidates = score_prefilter_signals(
            barcodes=barcodes,
            ocr_text=ocr_text,
            ocr_blocks=ocr_blocks,
            config=self._config,
        )
        measured_ms = round((perf_counter() - start) * 1000.0, 4)
        latency_ms = float(signal.get("latency_ms", measured_ms))
        return build_prediction_record(
            image_id=record.image_id,
            candidates=candidates,
            threshold=self._config.threshold,
            latency_ms=latency_ms,
            cost_usd=0.0,
        )


class VlmClientEvalStrategy(EvalStrategy):
    """EvalStrategy running a VLM classifier callable over DatasetRecord images."""

    def __init__(
        self,
        classify_fn: VlmClassifyFn,
        *,
        repo_root: Path = Path("."),
        config: VlmEvalConfig | None = None,
        fail_on_error: bool = False,
    ) -> None:
        self._classify_fn = classify_fn
        self._repo_root = repo_root
        self._config = config or VlmEvalConfig()
        self._fail_on_error = fail_on_error
        self.errors: list[tuple[str, str]] = []

    @property
    def strategy_name(self) -> StrategyName:
        return StrategyName.VISION_CLASSIFIER

    @property
    def model_version(self) -> str:
        return self._config.model_version

    def _load_image_base64(self, image_path: str) -> tuple[str, str]:
        path = Path(image_path)
        if not path.is_absolute():
            path = self._repo_root / path
        mime_type = _MIME_BY_SUFFIX.get(path.suffix.lower(), "image/jpeg")
        encoded = base64.b64encode(path.read_bytes()).decode("ascii")
        return encoded, mime_type

    def predict(self, record: DatasetRecord) -> PredictionRecord:
        start = perf_counter()
        try:
            image_b64, mime_type = self._load_image_base64(record.image_path)
            raw = self._classify_fn(image_b64, mime_type)
            calibrated = [
                ScoredCandidate(
                    domain=c.domain,
                    confidence=calibrate_confidence(
                        c.confidence, self._config.calibration_temperature
                    ),
                )
                for c in raw.candidates
            ]
            cost_usd = self._config.pricing.estimate_cost_usd(
                raw.prompt_tokens, raw.completion_tokens
            )
            elapsed_ms = round((perf_counter() - start) * 1000.0, 4)
            latency_ms = raw.latency_ms if raw.latency_ms is not None else elapsed_ms
        except (OSError, ValueError, TypeError, KeyError, RuntimeError) as exc:
            self.errors.append((record.image_id, f"{type(exc).__name__}: {exc}"))
            if self._fail_on_error:
                raise
            calibrated = []
            cost_usd = 0.0
            latency_ms = round((perf_counter() - start) * 1000.0, 4)

        return build_prediction_record(
            image_id=record.image_id,
            candidates=calibrated,
            threshold=self._config.threshold,
            latency_ms=latency_ms,
            cost_usd=cost_usd,
        )


class ManualBaselineEvalStrategy(EvalStrategy):
    """EvalStrategy representing the manual domain-selection baseline (AI/ML §9)."""

    def __init__(
        self,
        *,
        model_version: str = "manual-baseline-v1",
        default_latency_ms: float = 1500.0,
        prediction_set: PredictionSet | None = None,
    ) -> None:
        self._model_version = model_version
        self._default_latency_ms = default_latency_ms
        self._by_id: dict[str, PredictionRecord] = (
            {p.image_id: p for p in prediction_set.predictions}
            if prediction_set is not None
            else {}
        )

    @property
    def strategy_name(self) -> StrategyName:
        return StrategyName.MANUAL_BASELINE

    @property
    def model_version(self) -> str:
        return self._model_version

    def predict(self, record: DatasetRecord) -> PredictionRecord:
        if record.image_id in self._by_id:
            return self._by_id[record.image_id]
        if record.is_general_fallback or not record.ground_truth_domains:
            return PredictionRecord(
                image_id=record.image_id,
                candidates=[],
                predicted_domains=[],
                unresolved=True,
                latency_ms=self._default_latency_ms,
                cost_usd=0.0,
            )
        return PredictionRecord(
            image_id=record.image_id,
            candidates=[
                ScoredCandidate(domain=d, confidence=1.0)
                for d in record.ground_truth_domains
            ],
            predicted_domains=list(record.ground_truth_domains),
            unresolved=False,
            latency_ms=self._default_latency_ms,
            cost_usd=0.0,
        )
