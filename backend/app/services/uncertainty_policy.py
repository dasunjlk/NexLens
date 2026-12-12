"""Confidence threshold and ask-user fallback policy (ADR-05; HLD §3.6; T024)."""

from enum import Enum

from pydantic import BaseModel, ConfigDict, Field

from app.config.settings import ProxySettings, get_settings
from app.schemas.contracts import (
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    RouterStrategy,
)


class RoutingAction(str, Enum):
    """Action produced by the uncertainty policy for the UI/orchestrator."""

    AUTO_DISPATCH = "auto_dispatch"
    ASK_USER = "ask_user"
    GENERAL_DESCRIPTION_ONLY = "general_description_only"


class UncertaintyPolicyConfig(BaseModel):
    """Externalized thresholds and fallback rules for UncertaintyPolicy."""

    model_config = ConfigDict(extra="forbid")

    default_threshold: float = Field(default=0.5, ge=0.0, le=1.0)
    strategy_thresholds: dict[RouterStrategy, float] = Field(default_factory=dict)
    min_margin: float = Field(default=0.0, ge=0.0, le=1.0)
    max_prompt_candidates: int = Field(default=3, ge=1, le=5)
    allow_general_fallback: bool = True

    @classmethod
    def from_settings(
        cls,
        settings: ProxySettings | None = None,
    ) -> "UncertaintyPolicyConfig":
        """Build UncertaintyPolicyConfig from ProxySettings (env-backed)."""
        cfg = settings or get_settings()
        return cls(
            default_threshold=cfg.uncertainty_default_threshold,
            strategy_thresholds={
                RouterStrategy.DETERMINISTIC_PREFILTER: cfg.prefilter_threshold,
                RouterStrategy.VISION_CLASSIFIER: cfg.vlm_router_threshold,
            },
            min_margin=cfg.uncertainty_min_margin,
            max_prompt_candidates=cfg.uncertainty_max_prompt_candidates,
            allow_general_fallback=cfg.uncertainty_allow_general_fallback,
        )


class RoutingDecisionLog(BaseModel):
    """Structured local evaluation record for a routing decision (design.md §5.3)."""

    model_config = ConfigDict(extra="forbid")

    strategy: RouterStrategy | None = None
    top_confidence: float | None = Field(default=None, ge=0.0, le=1.0)
    threshold: float = Field(ge=0.0, le=1.0)
    action: RoutingAction
    selected_domains: list[RecognitionDomain] = Field(default_factory=list)
    overridden: bool = False
    latency_ms: float | None = Field(default=None, ge=0.0)
    cost_usd: float | None = Field(default=None, ge=0.0)


class UncertaintyDecision(BaseModel):
    """Policy evaluation result consumed by /recognize (T031) and UI (T034)."""

    model_config = ConfigDict(extra="forbid")

    action: RoutingAction
    router_output: RouterOutput
    prompt_candidates: list[RouterCandidate] = Field(default_factory=list)
    general_description_fallback: bool = True
    reason: str = Field(min_length=1)
    log: RoutingDecisionLog


class UncertaintyPolicy:
    """Evaluates RouterOutput against thresholds and ambiguity rules (T024)."""

    def __init__(self, config: UncertaintyPolicyConfig | None = None) -> None:
        self._config = config or UncertaintyPolicyConfig.from_settings()

    @property
    def config(self) -> UncertaintyPolicyConfig:
        return self._config

    def resolve_threshold(
        self,
        strategy: RouterStrategy | None = None,
        explicit_threshold: float | None = None,
    ) -> float:
        """Resolve effective threshold: explicit > strategy-specific > default."""
        if explicit_threshold is not None:
            return explicit_threshold
        if strategy is not None and strategy in self._config.strategy_thresholds:
            return self._config.strategy_thresholds[strategy]
        return self._config.default_threshold

    def evaluate(
        self,
        router_output: RouterOutput,
        *,
        threshold_override: float | None = None,
        cost_usd: float | None = None,
    ) -> UncertaintyDecision:
        """Apply confidence threshold and ambiguity margin to a RouterOutput."""
        threshold = self.resolve_threshold(
            strategy=router_output.strategy,
            explicit_threshold=threshold_override,
        )
        candidates = router_output.candidates
        top_confidence = candidates[0].confidence if candidates else None

        if not candidates:
            updated_output = RouterOutput(
                strategy=router_output.strategy,
                candidates=[],
                selected_domains=[],
                threshold=threshold,
                unresolved=True,
                general_description_fallback=self._config.allow_general_fallback,
                model_version=router_output.model_version,
                latency_ms=router_output.latency_ms,
            )
            return UncertaintyDecision(
                action=RoutingAction.GENERAL_DESCRIPTION_ONLY,
                router_output=updated_output,
                prompt_candidates=[],
                general_description_fallback=self._config.allow_general_fallback,
                reason="no_candidates",
                log=RoutingDecisionLog(
                    strategy=router_output.strategy,
                    top_confidence=None,
                    threshold=threshold,
                    action=RoutingAction.GENERAL_DESCRIPTION_ONLY,
                    selected_domains=[],
                    overridden=False,
                    latency_ms=router_output.latency_ms,
                    cost_usd=cost_usd,
                ),
            )

        below_threshold = candidates[0].confidence < threshold
        narrow_margin = (
            self._config.min_margin > 0.0
            and len(candidates) >= 2
            and (candidates[0].confidence - candidates[1].confidence)
            < self._config.min_margin
        )

        if below_threshold or narrow_margin:
            reason = "below_threshold" if below_threshold else "ambiguous_margin"
            prompt_candidates = candidates[: self._config.max_prompt_candidates]
            updated_output = RouterOutput(
                strategy=router_output.strategy,
                candidates=candidates,
                selected_domains=[],
                threshold=threshold,
                unresolved=True,
                general_description_fallback=self._config.allow_general_fallback,
                model_version=router_output.model_version,
                latency_ms=router_output.latency_ms,
            )
            return UncertaintyDecision(
                action=RoutingAction.ASK_USER,
                router_output=updated_output,
                prompt_candidates=prompt_candidates,
                general_description_fallback=self._config.allow_general_fallback,
                reason=reason,
                log=RoutingDecisionLog(
                    strategy=router_output.strategy,
                    top_confidence=top_confidence,
                    threshold=threshold,
                    action=RoutingAction.ASK_USER,
                    selected_domains=[],
                    overridden=False,
                    latency_ms=router_output.latency_ms,
                    cost_usd=cost_usd,
                ),
            )

        updated_output = RouterOutput(
            strategy=router_output.strategy,
            candidates=candidates,
            threshold=threshold,
            unresolved=False,
            general_description_fallback=self._config.allow_general_fallback,
            model_version=router_output.model_version,
            latency_ms=router_output.latency_ms,
        )
        return UncertaintyDecision(
            action=RoutingAction.AUTO_DISPATCH,
            router_output=updated_output,
            prompt_candidates=[],
            general_description_fallback=self._config.allow_general_fallback,
            reason="above_threshold",
            log=RoutingDecisionLog(
                strategy=router_output.strategy,
                top_confidence=top_confidence,
                threshold=threshold,
                action=RoutingAction.AUTO_DISPATCH,
                selected_domains=updated_output.selected_domains,
                overridden=False,
                latency_ms=router_output.latency_ms,
                cost_usd=cost_usd,
            ),
        )

    def apply_manual_override(
        self,
        chosen_domain: RecognitionDomain,
        *,
        latency_ms: float | None = None,
        cost_usd: float | None = None,
    ) -> UncertaintyDecision:
        """Record a user's manual domain selection from the uncertainty chooser."""
        override_output = RouterOutput(
            strategy=RouterStrategy.MANUAL_OVERRIDE,
            candidates=[
                RouterCandidate(
                    domain=chosen_domain,
                    confidence=1.0,
                    rationale="user_selected",
                )
            ],
            selected_domains=[chosen_domain],
            threshold=self._config.default_threshold,
            unresolved=False,
            general_description_fallback=self._config.allow_general_fallback,
            model_version="manual-override-v1",
            latency_ms=latency_ms,
        )
        return UncertaintyDecision(
            action=RoutingAction.AUTO_DISPATCH,
            router_output=override_output,
            prompt_candidates=[],
            general_description_fallback=self._config.allow_general_fallback,
            reason="manual_override",
            log=RoutingDecisionLog(
                strategy=RouterStrategy.MANUAL_OVERRIDE,
                top_confidence=1.0,
                threshold=self._config.default_threshold,
                action=RoutingAction.AUTO_DISPATCH,
                selected_domains=[chosen_domain],
                overridden=True,
                latency_ms=latency_ms,
                cost_usd=cost_usd,
            ),
        )
