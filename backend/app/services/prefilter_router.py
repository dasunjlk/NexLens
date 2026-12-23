"""Deterministic pre-filter router strategy (ADR-05; AI/ML §4.5; T022)."""

import re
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
from app.services.router import (
    BaseRouterStrategy,
    RouterStrategyMetadata,
    RouterStrategyRegistry,
)

_STRONG_MATH_OPERATORS = frozenset("=+×÷√∫∑∏≈≠≤≥±^")
_ALL_MATH_CHARS = _STRONG_MATH_OPERATORS | frozenset("-*/()")
_WEAK_MATH_PATTERN = re.compile(
    r"(?:(?<![A-Za-z])[A-Za-z](?![A-Za-z])\s*[-/]\s*[A-Za-z0-9]+"
    r"|[0-9]+\s*[-/]\s*(?<![A-Za-z])[A-Za-z](?![A-Za-z])"
    r"|[0-9]+\s*/\s*[0-9]+)"
)
_PROSE_WORD_PATTERN = re.compile(r"^[A-Za-z]{3,}$")
_MIN_PROSE_WORD_RATIO = 0.35


class PrefilterConfig(BaseModel):
    """Externalized thresholds and confidence scores for the pre-filter router."""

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

    @classmethod
    def from_settings(cls, settings: ProxySettings | None = None) -> "PrefilterConfig":
        """Build PrefilterConfig from ProxySettings (env-backed)."""
        cfg = settings or get_settings()
        return cls(
            threshold=cfg.prefilter_threshold,
            valid_barcode_confidence=cfg.prefilter_valid_barcode_confidence,
            invalid_barcode_confidence=cfg.prefilter_invalid_barcode_confidence,
            ocr_text_confidence=cfg.prefilter_ocr_text_confidence,
            math_symbol_confidence=cfg.prefilter_math_symbol_confidence,
            min_text_chars=cfg.prefilter_min_text_chars,
            min_text_blocks=cfg.prefilter_min_text_blocks,
            min_math_chars=cfg.prefilter_min_math_chars,
            math_symbol_ratio_threshold=cfg.prefilter_math_symbol_ratio_threshold,
            model_version=cfg.prefilter_model_version,
        )


def _prose_word_ratio(text: str) -> float:
    tokens = text.split()
    if not tokens:
        return 0.0
    prose_count = 0
    for token in tokens:
        cleaned = token.strip(".,;:!?\"'()[]{}")
        if _PROSE_WORD_PATTERN.match(cleaned):
            prose_count += 1
    return prose_count / len(tokens)


def _is_math_heavy(text: str, config: PrefilterConfig) -> bool:
    non_whitespace = "".join(text.split())
    if len(non_whitespace) < config.min_math_chars:
        return False
    has_strong_operator = any(ch in _STRONG_MATH_OPERATORS for ch in non_whitespace)
    has_weak_math = bool(_WEAK_MATH_PATTERN.search(text))
    if not has_strong_operator and not has_weak_math:
        return False
    math_char_count = sum(1 for ch in non_whitespace if ch in _ALL_MATH_CHARS)
    return (math_char_count / len(non_whitespace)) >= config.math_symbol_ratio_threshold


def score_prefilter_signals(
    *,
    barcodes: list[dict[str, Any]],
    ocr_text: str,
    ocr_blocks: list[str],
    config: PrefilterConfig,
) -> list[RouterCandidate]:
    """Deterministically score pre-extracted barcode and OCR perception signals."""
    candidates: list[RouterCandidate] = []

    valid_barcodes = [b for b in barcodes if bool(b.get("is_valid"))]
    if valid_barcodes:
        fmt = str(valid_barcodes[0].get("format") or "unknown")
        candidates.append(
            RouterCandidate(
                domain=RecognitionDomain.PACKAGED_PRODUCT,
                confidence=config.valid_barcode_confidence,
                label=fmt,
                rationale=f"valid_barcode:{fmt}",
            )
        )
    elif barcodes:
        fmt = str(barcodes[0].get("format") or "unknown")
        candidates.append(
            RouterCandidate(
                domain=RecognitionDomain.PACKAGED_PRODUCT,
                confidence=config.invalid_barcode_confidence,
                label=fmt,
                rationale=f"unverified_barcode:{fmt}",
            )
        )

    trimmed = ocr_text.strip()
    if trimmed:
        has_sufficient_text = len(trimmed) >= config.min_text_chars
        if _is_math_heavy(trimmed, config):
            candidates.append(
                RouterCandidate(
                    domain=RecognitionDomain.EQUATION,
                    confidence=config.math_symbol_confidence,
                    rationale="ocr_math_symbols",
                )
            )
            if (
                len(trimmed) >= config.min_text_chars * 2
                and _prose_word_ratio(trimmed) >= _MIN_PROSE_WORD_RATIO
            ):
                candidates.append(
                    RouterCandidate(
                        domain=RecognitionDomain.TEXT,
                        confidence=min(
                            config.ocr_text_confidence,
                            config.math_symbol_confidence,
                        ),
                        rationale="ocr_text_detected",
                    )
                )
        elif has_sufficient_text:
            candidates.append(
                RouterCandidate(
                    domain=RecognitionDomain.TEXT,
                    confidence=config.ocr_text_confidence,
                    rationale="ocr_text_detected",
                )
            )

    return candidates


class DeterministicPrefilterStrategy(BaseRouterStrategy):
    """Backend BaseRouterStrategy evaluating SS1 perception signals (I1 -> SS4)."""

    def __init__(self, config: PrefilterConfig | None = None) -> None:
        self._config = config or PrefilterConfig.from_settings()
        self._metadata = RouterStrategyMetadata(
            strategy_id="deterministic_prefilter",
            strategy_type=RouterStrategy.DETERMINISTIC_PREFILTER,
            version=self._config.model_version,
            description="Deterministic barcode checksum and OCR heuristic pre-filter",
        )

    @property
    def metadata(self) -> RouterStrategyMetadata:
        return self._metadata

    def route(
        self,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        start = perf_counter()
        effective_threshold = self._config.threshold if threshold is None else threshold

        metadata = pipeline_input.context.metadata
        raw_barcodes = metadata.get("barcodes")
        barcodes: list[dict[str, Any]] = (
            [b for b in raw_barcodes if isinstance(b, dict)]
            if isinstance(raw_barcodes, list)
            else []
        )

        raw_ocr = metadata.get("ocr")
        ocr_text = ""
        ocr_blocks: list[str] = []
        if isinstance(raw_ocr, dict):
            ocr_text = str(raw_ocr.get("text") or "")
            raw_blocks = raw_ocr.get("blocks")
            if isinstance(raw_blocks, list):
                ocr_blocks = [str(b) for b in raw_blocks if str(b).strip()]
        elif pipeline_input.context.text_context:
            ocr_text = pipeline_input.context.text_context

        candidates = score_prefilter_signals(
            barcodes=barcodes,
            ocr_text=ocr_text,
            ocr_blocks=ocr_blocks,
            config=self._config,
        )
        latency_ms = round((perf_counter() - start) * 1000.0, 4)

        return RouterOutput(
            strategy=RouterStrategy.DETERMINISTIC_PREFILTER,
            candidates=candidates,
            threshold=effective_threshold,
            model_version=self._config.model_version,
            latency_ms=latency_ms,
        )


def register_prefilter_strategy(
    registry: RouterStrategyRegistry,
    config: PrefilterConfig | None = None,
) -> DeterministicPrefilterStrategy:
    """Instantiate and register DeterministicPrefilterStrategy in registry."""
    strategy = DeterministicPrefilterStrategy(config=config)
    registry.register(strategy)
    return strategy
