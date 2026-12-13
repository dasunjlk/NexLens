from fastapi import APIRouter

from app.routers.gemini import router as gemini_router
from app.routers.health import router as health_router
from app.routers.recognize import router as recognize_router

router = APIRouter()
router.include_router(health_router)
router.include_router(recognize_router)
router.include_router(gemini_router)

__all__ = ["router"]
