import asyncio
from math import ceil
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, status

from app.config import ProxySettings
from app.schemas.contracts import RecognitionDomain, UnifiedResult
from app.schemas.proxy import RecognizeRequest, RecognizeResponse
from app.services.auth import AuthenticatedUser, require_authenticated_user
from app.services.pipeline import PipelineRegistry
from app.services.router import RouterStrategyRegistry
from app.services.uncertainty_policy import RoutingAction, UncertaintyPolicy

router = APIRouter(prefix="/v1", tags=["recognize"])


def _resolve_strategy_id(
    router_registry: RouterStrategyRegistry,
    requested_strategy_id: str | None,
) -> str:
    if requested_strategy_id is not None:
        return requested_strategy_id
    strategies = {item.strategy_id for item in router_registry.list_strategies()}
    for preferred in ("deterministic_prefilter", "vision_classifier"):
        if preferred in strategies:
            return preferred
    if strategies:
        return next(iter(strategies))
    raise HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail="No router strategy is registered",
    )


def _run_pipelines_for_domains(
    pipeline_registry: PipelineRegistry,
    domains: list[RecognitionDomain],
    payload: RecognizeRequest,
) -> tuple[dict[str, UnifiedResult], dict[str, str]]:
    results: dict[str, UnifiedResult] = {}
    errors: dict[str, str] = {}

    for domain in domains:
        domain_pipelines = list(pipeline_registry.get_for_domain(domain))
        if not domain_pipelines:
            errors[domain.value] = f"No pipeline registered for domain '{domain.value}'"
            continue

        pipeline = domain_pipelines[0]
        pipeline_id = pipeline.metadata.pipeline_id
        try:
            results[domain.value] = pipeline_registry.execute(
                domain,
                pipeline_id,
                payload.input,
            )
        except Exception:  # noqa: BLE001
            errors[domain.value] = "pipeline_execution_failed"

    return results, errors


@router.post("/recognize", response_model=RecognizeResponse)
async def recognize(
    payload: RecognizeRequest,
    request: Request,
    user: Annotated[AuthenticatedUser, Depends(require_authenticated_user)],
) -> RecognizeResponse:
    settings: ProxySettings | None = getattr(request.app.state, "settings", None)
    raw_image_b64 = payload.input.context.metadata.get("image_base64")
    if (
        settings is not None
        and isinstance(raw_image_b64, str)
        and len(raw_image_b64) > settings.max_image_base64_length
    ):
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail="image_base64 exceeds maximum allowed size",
        )

    retry_after = request.app.state.rate_limiter.try_acquire(user.user_id)
    if retry_after is not None:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Request rate limit exceeded",
            headers={"Retry-After": str(max(1, ceil(retry_after)))},
        )

    policy: UncertaintyPolicy = getattr(
        request.app.state, "uncertainty_policy", UncertaintyPolicy()
    )
    router_registry: RouterStrategyRegistry = getattr(
        request.app.state, "router_registry", RouterStrategyRegistry()
    )
    pipeline_registry: PipelineRegistry = getattr(
        request.app.state, "pipeline_registry", PipelineRegistry()
    )

    router_warnings: list[str] = []
    degraded_reason: str | None = None
    if payload.override_domain is not None:
        decision = policy.apply_manual_override(payload.override_domain)
    else:
        strategy_id = _resolve_strategy_id(router_registry, payload.strategy_id)
        try:
            router_output = router_registry.route_with(
                strategy_id,
                payload.input,
                threshold=payload.threshold,
            )
        except KeyError as exc:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=str(exc),
            ) from exc

        strategy = router_registry.get(strategy_id)
        if strategy is not None:
            reason = getattr(strategy, "last_degraded_reason", None)
            if isinstance(reason, str) and reason:
                degraded_reason = reason
                router_warnings.append(f"router_degraded:{reason}")

        decision = policy.evaluate(
            router_output,
            threshold_override=payload.threshold,
        )

    results: dict[str, UnifiedResult] = {}
    errors: dict[str, str] = {}
    if decision.action is RoutingAction.AUTO_DISPATCH:
        results, errors = await asyncio.to_thread(
            _run_pipelines_for_domains,
            pipeline_registry,
            decision.router_output.selected_domains,
            payload,
        )

    response = RecognizeResponse(
        action=decision.action,
        router_output=decision.router_output,
        prompt_candidates=decision.prompt_candidates,
        general_description_fallback=decision.general_description_fallback,
        decision_reason=getattr(decision, "reason", None),
        results=results,
        errors=errors,
        router_warnings=router_warnings,
        degraded_reason=degraded_reason,
    )
    request.state.usage_model = getattr(decision.router_output, "model_version", None)
    request.state.prompt_tokens = 0
    request.state.completion_tokens = 0
    request.state.total_tokens = 0
    return response
