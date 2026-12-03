from fastapi import APIRouter

from app.modules.products.router import router as products_router
from app.modules.storage_zones.router import router as storage_zones_router
from app.modules.users.router import router as users_router

api_router = APIRouter()
api_router.include_router(products_router)
api_router.include_router(storage_zones_router)
api_router.include_router(users_router)


@api_router.get("/health", tags=["health"])
async def health() -> dict[str, str]:
    """Проверка работы HTTP-приложения без обращения к БД."""
    return {"status": "ok"}
