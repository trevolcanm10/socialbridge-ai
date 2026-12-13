from fastapi import APIRouter

from modules.identity.router import router as identity_router

router = APIRouter(prefix="/api/v1")
router.include_router(identity_router)


@router.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
