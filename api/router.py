from fastapi import APIRouter

from modules.identity.router import router as identity_router
from modules.inclusion.router import router as inclusion_router

router = APIRouter(prefix="/api/v1")
router.include_router(identity_router)
router.include_router(inclusion_router)


@router.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
