import logging
import re
import time
from math import ceil
from uuid import uuid4

from fastapi import FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.config import ProxySettings, get_settings
from app.routers import router
from app.schemas.proxy import ProxyErrorCode, ProxyErrorResponse
from app.services import GeminiClient
from app.services.cost_tracking import CostTracker
from app.services.gemini_client import GeminiClientError
from app.services.pipeline import PipelineRegistry
from app.services.prefilter_router import PrefilterConfig, register_prefilter_strategy
from app.services.rate_limit import SlidingWindowRateLimiter
from app.services.router import RouterStrategyRegistry
from app.services.uncertainty_policy import UncertaintyPolicy, UncertaintyPolicyConfig
from app.services.vlm_router import VlmRouterConfig, register_vlm_strategy


def create_app(
    settings: ProxySettings | None = None,
    gemini_client: GeminiClient | None = None,
    rate_limiter: SlidingWindowRateLimiter | None = None,
) -> FastAPI:
    app_settings = settings or get_settings()
    logger = logging.getLogger(__name__)
    application = FastAPI(title="NexLens API Proxy", version="1.0.0")
    application.state.settings = app_settings
    application.state.gemini_client = (
        gemini_client if gemini_client is not None else GeminiClient(app_settings)
    )
    application.state.rate_limiter = (
        rate_limiter
        if rate_limiter is not None
        else SlidingWindowRateLimiter(
            app_settings.rate_limit_requests_per_minute,
        )
    )
    application.dependency_overrides[get_settings] = lambda: app_settings
    router_registry = RouterStrategyRegistry()
    register_prefilter_strategy(
        router_registry,
        config=PrefilterConfig.from_settings(app_settings),
    )
    register_vlm_strategy(
        router_registry,
        gemini_client=application.state.gemini_client,
        config=VlmRouterConfig.from_settings(app_settings),
    )
    application.state.router_registry = router_registry

    pipeline_registry = PipelineRegistry()
    try:
        from app.schemas.contracts import RecognitionDomain
        from app.services.equation_pipeline import EquationPipeline

        eq_pipeline = EquationPipeline(gemini_client=application.state.gemini_client)
        pipeline_registry.register(eq_pipeline, domain=RecognitionDomain.EQUATION)
    except Exception as exc:
        logger.critical("Failed to register EquationPipeline: %s", exc, exc_info=True)
        application.state.equation_pipeline_error = str(exc)
        application.state.pipeline_degraded = True
    try:
        from app.services.food_pipeline import FoodPipeline

        food_pipeline = FoodPipeline(gemini_client=application.state.gemini_client)
        pipeline_registry.register(
            food_pipeline, domain=RecognitionDomain.PREPARED_FOOD
        )
    except Exception as exc:
        logger.critical("Failed to register FoodPipeline: %s", exc, exc_info=True)
        application.state.food_pipeline_error = str(exc)
        application.state.pipeline_degraded = True
    application.state.pipeline_registry = pipeline_registry

    application.state.uncertainty_policy = UncertaintyPolicy(
        config=UncertaintyPolicyConfig.from_settings(app_settings)
    )
    cost_tracker = CostTracker()
    application.state.cost_tracker = cost_tracker

    @application.middleware("http")
    async def track_cost_and_latency(request: Request, call_next):
        request_id = _resolve_request_id(request)
        request.state.request_id = request_id
        start = time.perf_counter()
        status_code = 500
        response = None
        try:
            response = await call_next(request)
            status_code = response.status_code
            return response
        except Exception:
            status_code = 500
            raise
        finally:
            latency_ms = (time.perf_counter() - start) * 1000.0
            model = getattr(request.state, "usage_model", None)
            prompt_tokens = int(getattr(request.state, "prompt_tokens", 0) or 0)
            completion_tokens = int(getattr(request.state, "completion_tokens", 0) or 0)
            total_tokens_raw = getattr(request.state, "total_tokens", None)
            total_tokens = (
                int(total_tokens_raw)
                if total_tokens_raw is not None
                else prompt_tokens + completion_tokens
            )
            cost_tracker.record(
                request_id=request_id,
                method=request.method,
                path=request.url.path,
                status_code=status_code,
                latency_ms=latency_ms,
                model=model,
                prompt_tokens=prompt_tokens,
                completion_tokens=completion_tokens,
                total_tokens=total_tokens,
            )
            if response is not None:
                response.headers["X-Request-ID"] = request_id
                response.headers["X-Response-Time-Ms"] = f"{latency_ms:.3f}"

    application.include_router(router)

    @application.exception_handler(HTTPException)
    async def handle_http_error(
        request: Request,
        exc: HTTPException,
    ) -> JSONResponse:
        del request
        code, message = _http_error_details(exc.status_code)
        error = ProxyErrorResponse(
            code=code,
            message=message,
            request_id=uuid4().hex,
        )
        return JSONResponse(
            status_code=exc.status_code,
            content=error.model_dump(mode="json"),
            headers=exc.headers,
        )

    @application.exception_handler(RequestValidationError)
    async def handle_validation_error(
        request: Request,
        exc: RequestValidationError,
    ) -> JSONResponse:
        del request, exc
        error = ProxyErrorResponse(
            code=ProxyErrorCode.INVALID_REQUEST,
            message="Request validation failed",
            request_id=uuid4().hex,
        )
        return JSONResponse(
            status_code=422,
            content=error.model_dump(mode="json"),
        )

    @application.exception_handler(GeminiClientError)
    async def handle_gemini_error(
        request: Request,
        exc: GeminiClientError,
    ) -> JSONResponse:
        del request
        error = ProxyErrorResponse(
            code=exc.error_code,
            message=exc.safe_message,
            request_id=uuid4().hex,
        )
        headers = {}
        if exc.retry_after is not None:
            headers["Retry-After"] = str(max(1, ceil(exc.retry_after)))
        return JSONResponse(
            status_code=exc.status_code,
            content=error.model_dump(mode="json"),
            headers=headers,
        )

    return application


_REQUEST_ID_PATTERN = re.compile(r"^[A-Za-z0-9._-]{1,128}$")


def _resolve_request_id(request: Request) -> str:
    candidate = (request.headers.get("X-Request-ID") or "").strip()
    if candidate and _REQUEST_ID_PATTERN.match(candidate):
        return candidate
    return uuid4().hex


def _http_error_details(status_code: int) -> tuple[ProxyErrorCode, str]:
    if status_code in (401, 403):
        return ProxyErrorCode.UNAUTHORIZED, "Authentication required"
    if status_code == 429:
        return ProxyErrorCode.RATE_LIMITED, "Request rate limit exceeded"
    if status_code in (408, 504):
        return ProxyErrorCode.UPSTREAM_TIMEOUT, "Upstream request timed out"
    if status_code == 502:
        return (
            ProxyErrorCode.INVALID_UPSTREAM_RESPONSE,
            "Upstream service returned an invalid response",
        )
    if status_code == 503:
        return ProxyErrorCode.UPSTREAM_UNAVAILABLE, "Upstream service unavailable"
    if 400 <= status_code < 500:
        return ProxyErrorCode.INVALID_REQUEST, "Request could not be completed"
    return ProxyErrorCode.UPSTREAM_UNAVAILABLE, "Request could not be completed"


app = create_app()
