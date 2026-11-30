from dataclasses import dataclass
from typing import Annotated, Any

import httpx
from fastapi import Depends, Header, HTTPException

from app.config import ProxySettings, get_settings


@dataclass(frozen=True)
class AuthenticatedUser:
    user_id: str


def extract_bearer_token(authorization: str | None) -> str:
    if authorization is None:
        raise HTTPException(status_code=401, detail="Authentication required")

    scheme, separator, credentials = authorization.partition(" ")
    token = credentials.strip()
    if (
        not separator
        or scheme.lower() != "bearer"
        or not token
        or any(character.isspace() for character in token)
    ):
        raise HTTPException(status_code=401, detail="Authentication required")
    return token


async def verify_supabase_token(
    token: str,
    settings: ProxySettings,
    transport: httpx.AsyncBaseTransport | None = None,
) -> AuthenticatedUser:
    if settings.supabase_url is None or settings.supabase_anon_key is None:
        raise HTTPException(
            status_code=503,
            detail="Authentication service is not configured",
        )

    url = f"{settings.supabase_url!s}".rstrip("/") + "/auth/v1/user"
    headers = {
        "Authorization": f"Bearer {token}",
        "apikey": settings.supabase_anon_key.get_secret_value(),
    }

    try:
        async with httpx.AsyncClient(
            timeout=settings.supabase_auth_timeout_seconds,
            transport=transport,
        ) as client:
            response = await client.get(url, headers=headers)
    except httpx.RequestError:
        raise HTTPException(
            status_code=503,
            detail="Authentication service is unavailable",
        ) from None

    if response.status_code in (401, 403):
        raise HTTPException(status_code=401, detail="Invalid bearer token")
    if not response.is_success:
        raise HTTPException(
            status_code=503,
            detail="Authentication service is unavailable",
        )

    try:
        payload: Any = response.json()
    except ValueError:
        raise HTTPException(
            status_code=502,
            detail="Authentication service returned an invalid response",
        ) from None

    if not isinstance(payload, dict):
        raise HTTPException(
            status_code=502,
            detail="Authentication service returned an invalid response",
        )
    user_id = payload.get("id")
    if not isinstance(user_id, str) or not user_id.strip():
        raise HTTPException(
            status_code=502,
            detail="Authentication service returned an invalid response",
        )
    return AuthenticatedUser(user_id=user_id)


async def require_authenticated_user(
    settings: Annotated[ProxySettings, Depends(get_settings)],
    authorization: Annotated[str | None, Header()] = None,
) -> AuthenticatedUser:
    token = extract_bearer_token(authorization)
    return await verify_supabase_token(token, settings)
