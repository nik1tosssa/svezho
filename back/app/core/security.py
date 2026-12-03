from functools import lru_cache
from uuid import UUID

import jwt
from fastapi import HTTPException
from jwt import PyJWKClient
from jwt.exceptions import PyJWKClientConnectionError
from starlette.concurrency import run_in_threadpool

from app.core.config import get_settings
from app.modules.users.schemas import UserRead


@lru_cache
def jwks_client(url: str) -> PyJWKClient:
    return PyJWKClient(url + "/auth/v1/.well-known/jwks.json", timeout=10, lifespan=300)


async def verify_token(token: str) -> UserRead:
    url = get_settings().supabase_url.rstrip("/")
    if not url.startswith("https://"):
        raise HTTPException(503, "SUPABASE_URL не настроен")
    try:
        key = await run_in_threadpool(jwks_client(url).get_signing_key_from_jwt, token)
        claims = jwt.decode(
            token,
            key.key,
            algorithms=["ES256", "RS256"],
            audience="authenticated",
            issuer=url + "/auth/v1",
            options={"require": ["exp", "iat", "sub", "iss", "aud"]},
        )
        if claims.get("role") != "authenticated":
            raise ValueError("Invalid role")
        return UserRead(id=UUID(claims["sub"]), email=claims.get("email"))
    except PyJWKClientConnectionError:
        raise HTTPException(503, "Сервис авторизации временно недоступен") from None
    except (jwt.PyJWTError, ValueError, TypeError, KeyError):
        raise HTTPException(
            401, "Недействительный токен", headers={"WWW-Authenticate": "Bearer"}
        ) from None
