from fastapi import APIRouter

from modules.identity.router import router as identity_router
from modules.inclusion.router import router as inclusion_router
from modules.planner.router import router as planner_router
from modules.wellbeing.router import router as wellbeing_router

router = APIRouter(prefix="/api/v1")
router.include_router(identity_router)
router.include_router(inclusion_router)
router.include_router(planner_router)
router.include_router(wellbeing_router)


@router.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
