from math import ceil
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, status

from app.config import ProxySettings
from app.schemas.proxy import GeminiGenerateRequest, GeminiGenerateResponse
from app.services.auth import AuthenticatedUser, require_authenticated_user

router = APIRouter(prefix="/v1/gemini", tags=["gemini"])


@router.post("/generate", response_model=GeminiGenerateResponse)
async def generate(
    payload: GeminiGenerateRequest,
    request: Request,
    user: Annotated[AuthenticatedUser, Depends(require_authenticated_user)],
) -> GeminiGenerateResponse:
    settings: ProxySettings | None = getattr(request.app.state, "settings", None)
    if (
        settings is not None
        and payload.image_base64 is not None
        and len(payload.image_base64) > settings.max_image_base64_length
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

    return await request.app.state.gemini_client.generate(payload)
