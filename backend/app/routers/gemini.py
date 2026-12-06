from math import ceil
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, status

from app.schemas.proxy import GeminiGenerateRequest, GeminiGenerateResponse
from app.services.auth import AuthenticatedUser, require_authenticated_user

router = APIRouter(prefix="/v1/gemini", tags=["gemini"])


@router.post("/generate", response_model=GeminiGenerateResponse)
async def generate(
    payload: GeminiGenerateRequest,
    request: Request,
    user: Annotated[AuthenticatedUser, Depends(require_authenticated_user)],
) -> GeminiGenerateResponse:
    retry_after = request.app.state.rate_limiter.try_acquire(user.user_id)
    if retry_after is not None:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Request rate limit exceeded",
            headers={"Retry-After": str(max(1, ceil(retry_after)))},
        )

    return await request.app.state.gemini_client.generate(payload)
